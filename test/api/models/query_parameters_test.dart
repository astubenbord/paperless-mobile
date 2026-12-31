import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:paperless_mobile/api/models/document_filter.dart';
import 'package:paperless_mobile/api/models/query_parameters/asn_query_parameter.dart';
import 'package:paperless_mobile/api/models/query_parameters/query_parameters.dart';

void main() {
  group('TextQuery', () {
    test('preserves each search mode and emits its query parameter', () {
      final cases = <(TextQuery, String)>[
        (const TextQuery.title('invoice'), 'title__icontains'),
        (const TextQuery.titleSearch('invoice'), 'title_search'),
        (const TextQuery.titleAndContent('invoice'), 'title_content'),
        (const TextQuery.simpleText('invoice'), 'text'),
        (const TextQuery.extended('invoice'), 'query'),
        (
          const TextQuery(queryType: QueryType.asn, queryText: 'invoice'),
          'asn',
        ),
      ];

      for (final (query, key) in cases) {
        final json = {'query_type': key, 'query_text': 'invoice'};
        expect(query.toJson(), json);
        expect(TextQuery.fromJson(json), query);
        expect(query.toQueryParameter(), {key: 'invoice'});
      }
    });

    test('omits empty and null search text and reads defaults', () {
      expect(const TextQuery.title('').toQueryParameter(), isEmpty);
      expect(const TextQuery.extended(null).toQueryParameter(), isEmpty);
      final query = TextQuery.fromJson({});
      expect(query.queryType, QueryType.titleAndContent);
      expect(query.queryText, isNull);
      expect(query.toQueryParameter(), isEmpty);
      expect(
        () => TextQuery.fromJson({'query_type': 'unknown'}),
        throwsArgumentError,
      );
    });
  });

  group('DateRangeQuery', () {
    test('preserves unset and relative dates across fields and units', () {
      const unset = UnsetDateRangeQuery();
      expect(unset.toJson(), {'type': 'UnsetDateRangeQuery'});
      expect(
        DateRangeQuery.fromJson({'type': 'UnsetDateRangeQuery'}),
        isA<UnsetDateRangeQuery>(),
      );
      for (final field in DateRangeQueryField.values) {
        expect(unset.toQueryParameter(field), isEmpty);
        for (final unit in DateRangeUnit.values) {
          final query = RelativeDateRangeQuery(3, unit);
          final json = {
            'type': 'RelativeDateRangeQuery',
            'offset': 3,
            'unit': unit.name,
          };
          expect(query.toJson(), json);
          expect(DateRangeQuery.fromJson(json), query);
          expect(query.toQueryParameter(field), {
            'query': '${field.name}:[-3 ${unit.name} to now]',
          });
        }
      }
      expect(
        DateRangeQuery.fromJson({'type': 'RelativeDateRangeQuery'}),
        const RelativeDateRangeQuery(),
      );
    });

    test('serializes inclusive absolute bounds around leap and year ends', () {
      final query = AbsoluteDateRangeQuery(
        after: DateTime(2024, 3, 1),
        before: DateTime(2024, 12, 31),
      );
      final json = {
        'type': 'AbsoluteDateRangeQuery',
        'after': '2024-03-01T00:00:00.000',
        'before': '2024-12-31T00:00:00.000',
      };
      expect(query.toJson(), json);
      expect(DateRangeQuery.fromJson(json), query);
      for (final field in DateRangeQueryField.values) {
        expect(query.toQueryParameter(field), {
          '${field.name}__date__gt': '2024-02-29',
          '${field.name}__date__lt': '2025-01-01',
        });
      }
    });

    test('supports open-ended bounds and rejects unknown date variants', () {
      final after = AbsoluteDateRangeQuery(after: DateTime(2024, 1, 1));
      final before = AbsoluteDateRangeQuery(before: DateTime(2024, 2, 29));
      expect(after.toQueryParameter(DateRangeQueryField.created), {
        'created__date__gt': '2023-12-31',
      });
      expect(before.toQueryParameter(DateRangeQueryField.added), {
        'added__date__lt': '2024-03-01',
      });
      expect(DateRangeQuery.fromJson(after.toJson()), after);
      expect(DateRangeQuery.fromJson(before.toJson()), before);
      expect(
        () => DateRangeQuery.fromJson({'type': 'unknown'}),
        throwsUnimplementedError,
      );
    });

    test('converts an absolute UTC timestamp to local time when reading', () {
      final query =
          DateRangeQuery.fromJson({
                'type': 'AbsoluteDateRangeQuery',
                'after': '2024-03-31T12:00:00Z',
              })
              as AbsoluteDateRangeQuery;
      expect(query.after, DateTime.parse('2024-03-31T12:00:00Z').toLocal());
      expect(query.before, isNull);
    });
  });

  group('TagsQuery', () {
    test(
      'preserves variants and emits correct inclusion and exclusion keys',
      () {
        final cases = <(TagsQuery, Map<String, dynamic>, Map<String, String>)>[
          (
            const TagsQuery.notAssigned(),
            {'runtimeType': 'notAssigned'},
            {'is_tagged': '0'},
          ),
          (
            const TagsQuery.anyAssigned(),
            {'runtimeType': 'anyAssigned', 'tag_ids': <int>[]},
            {'is_tagged': '1'},
          ),
          (
            const TagsQuery.anyAssigned(tagIds: [1, 3]),
            {
              'runtimeType': 'anyAssigned',
              'tag_ids': [1, 3],
            },
            {'tags__id__in': '1,3'},
          ),
          (
            const TagsQuery.ids(include: [1, 3], exclude: [2, 4]),
            {
              'runtimeType': 'ids',
              'include': [1, 3],
              'exclude': [2, 4],
            },
            {'tags__id__all': '1,3', 'tags__id__none': '2,4'},
          ),
          (
            const TagsQuery.ids(),
            {'runtimeType': 'ids', 'include': <int>[], 'exclude': <int>[]},
            {},
          ),
        ];

        for (final (query, json, params) in cases) {
          expect(query.toJson(), json);
          expect(TagsQuery.fromJson(json), query);
          expect(query.toQueryParameter(), params);
        }
        expect(
          TagsQuery.fromJson({'runtimeType': 'ids'}),
          const TagsQuery.ids(),
        );
        expect(
          TagsQuery.fromJson({'runtimeType': 'anyAssigned'}),
          const TagsQuery.anyAssigned(),
        );
        expect(const TagsQuery.ids(include: [1]).toQueryParameter(), {
          'tags__id__all': '1',
        });
        expect(const TagsQuery.ids(exclude: [2]).toQueryParameter(), {
          'tags__id__none': '2',
        });
        expect(
          () => TagsQuery.fromJson({'runtimeType': 'unknown'}),
          throwsA(isA<CheckedFromJsonException>()),
        );
      },
    );
  });

  group('IdQueryParameter', () {
    test('preserves all variants and emits field-specific parameters', () {
      final cases =
          <(IdQueryParameter, Map<String, dynamic>, Map<String, String>)>[
            (const IdQueryParameter.unset(), {'runtimeType': 'unset'}, {}),
            (
              const IdQueryParameter.notAssigned(),
              {'runtimeType': 'notAssigned'},
              {'correspondent__isnull': '1'},
            ),
            (
              const IdQueryParameter.anyAssigned(),
              {'runtimeType': 'anyAssigned'},
              {'correspondent__isnull': '0'},
            ),
            (
              const IdQueryParameter.include(ids: [2, 5]),
              {
                'runtimeType': 'include',
                'ids': [2, 5],
              },
              {'correspondent__id__in': '2,5'},
            ),
            (
              const IdQueryParameter.exclude(ids: [3, 7]),
              {
                'runtimeType': 'exclude',
                'ids': [3, 7],
              },
              {'correspondent__id__none': '3,7'},
            ),
            (
              IdQueryParameter.single(id: 9),
              {'runtimeType': 'single', 'id': 9},
              {'correspondent__id': '9'},
            ),
          ];

      for (final (query, json, params) in cases) {
        expect(query.toJson(), json);
        expect(IdQueryParameter.fromJson(json), query);
        expect(query.toQueryParameter('correspondent'), params);
      }
      expect(
        const IdQueryParameter.include(ids: [2]).toQueryParameter('owner'),
        {'owner__id__in': '2'},
      );
      expect(
        () => IdQueryParameter.fromJson({'runtimeType': 'include'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('AsnQueryParameter', () {
    test('preserves each variant and its API parameter', () {
      final cases =
          <(AsnQueryParameter, Map<String, dynamic>, Map<String, Object>)>[
            (
              AsnQueryParameter.empty(),
              {'runtimeType': 'empty'},
              {'archive_serial_number__isnull': true},
            ),
            (
              AsnQueryParameter.notEmpty(),
              {'runtimeType': 'notEmpty'},
              {'archive_serial_number__isnull': false},
            ),
            (
              AsnQueryParameter.equals(value: 0),
              {'runtimeType': 'equals', 'value': 0},
              {'archive_serial_number': 0},
            ),
            (
              AsnQueryParameter.greaterThan(value: 10),
              {'runtimeType': 'greaterThan', 'value': 10},
              {'archive_serial_number__gt': 10},
            ),
            (
              AsnQueryParameter.lessThan(value: 20),
              {'runtimeType': 'lessThan', 'value': 20},
              {'archive_serial_number__lt': 20},
            ),
          ];

      for (final (query, json, params) in cases) {
        expect(query.toJson(), json);
        expect(AsnQueryParameter.fromJson(json), query);
        expect(query.toQueryParameter(), params);
      }
      expect(
        () => AsnQueryParameter.fromJson({'runtimeType': 'equals'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  test('DocumentFilter round-trips nested queries through encoded JSON', () {
    final filter = DocumentFilter(
      correspondent: const IdQueryParameter.include(ids: [1, 2]),
      owner: const IdQueryParameter.notAssigned(),
      archiveSerialNumber: AsnQueryParameter.greaterThan(value: 12),
      tags: const TagsQuery.ids(include: [3, 4], exclude: [5]),
      query: const TextQuery.extended('invoice'),
      created: const RelativeDateRangeQuery(2, DateRangeUnit.month),
      added: AbsoluteDateRangeQuery(before: DateTime(2024, 2, 29)),
    );

    final encoded = jsonEncode(filter.toJson());
    final decoded = DocumentFilter.fromJson(
      jsonDecode(encoded) as Map<String, dynamic>,
    );
    expect(decoded, filter);
    expect(decoded.toQueryParameters(), {
      'page': 1,
      'page_size': 25,
      'ordering': '-created',
      'correspondent__id__in': '1,2',
      'owner__isnull': '1',
      'archive_serial_number__gt': 12,
      'tags__id__all': '3,4',
      'tags__id__none': '5',
      'added__date__lt': '2024-03-01',
      'query': 'created:[-2 month to now],invoice',
    });
  });
}
