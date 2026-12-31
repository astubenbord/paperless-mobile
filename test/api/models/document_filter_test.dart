import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/api/models/document_filter.dart';
import 'package:paperless_mobile/api/models/query_parameters/asn_query_parameter.dart';
import 'package:paperless_mobile/api/models/query_parameters/query_parameters.dart';

void main() {
  group('DocumentFilter JSON', () {
    test('restores defaults when fields are absent', () {
      final filter = DocumentFilter.fromJson({});
      expect(filter, const DocumentFilter());
      expect(filter.toQueryParameters(), {
        'page': 1,
        'page_size': 25,
        'ordering': '-created',
      });
    });

    test('round-trips every field through persisted JSON', () {
      final filter = DocumentFilter(
        documentType: const IdQueryParameter.include(ids: [1, 2]),
        correspondent: const IdQueryParameter.notAssigned(),
        storagePath: const IdQueryParameter.exclude(ids: [3, 4]),
        archiveSerialNumber: AsnQueryParameter.equals(value: 0),
        tags: const TagsQuery.ids(include: [5, 6], exclude: [7]),
        sortField: SortField.correspondentName,
        sortOrder: SortOrder.ascending,
        page: 2,
        pageSize: 50,
        query: const TextQuery.titleSearch('invoice'),
        added: const RelativeDateRangeQuery(2, DateRangeUnit.week),
        created: AbsoluteDateRangeQuery(
          after: DateTime(2024, 1, 1),
          before: DateTime(2024, 12, 31),
        ),
        modified: const RelativeDateRangeQuery(3, DateRangeUnit.month),
        owner: IdQueryParameter.single(id: 8),
        moreLike: 9,
        selectedView: 10,
        fields: const ['id', 'title'],
        documentIds: const [11, 12],
        hasDuplicates: false,
        contentContains: 'receipt',
        isInInbox: false,
        createdYear: 2024,
        createdMonth: 2,
        createdDay: 29,
        customFieldValue: 'paid',
        customFieldsAll: const [13, 14],
        customFieldsAny: const [15, 16],
        customFieldsNone: const [17, 18],
        hasCustomFields: false,
        customFieldsQuery: '[13,"exact","paid"]',
        sharedByUser: 19,
        mimeType: 'application/pdf',
      );
      final json = <String, dynamic>{
        'document_type': {
          'runtimeType': 'include',
          'ids': [1, 2],
        },
        'correspondent': {'runtimeType': 'notAssigned'},
        'storage_path': {
          'runtimeType': 'exclude',
          'ids': [3, 4],
        },
        'archive_serial_number': {'runtimeType': 'equals', 'value': 0},
        'tags': {
          'runtimeType': 'ids',
          'include': [5, 6],
          'exclude': [7],
        },
        'sort_field': 'correspondent__name',
        'sort_order': 'ascending',
        'page': 2,
        'page_size': 50,
        'query': {'query_type': 'title_search', 'query_text': 'invoice'},
        'added': {
          'type': 'RelativeDateRangeQuery',
          'offset': 2,
          'unit': 'week',
        },
        'created': {
          'type': 'AbsoluteDateRangeQuery',
          'after': '2024-01-01T00:00:00.000',
          'before': '2024-12-31T00:00:00.000',
        },
        'modified': {
          'type': 'RelativeDateRangeQuery',
          'offset': 3,
          'unit': 'month',
        },
        'owner': {'runtimeType': 'single', 'id': 8},
        'more_like': 9,
        'selected_view': 10,
        'fields': ['id', 'title'],
        'document_ids': [11, 12],
        'has_duplicates': false,
        'content_contains': 'receipt',
        'is_in_inbox': false,
        'created_year': 2024,
        'created_month': 2,
        'created_day': 29,
        'custom_field_value': 'paid',
        'custom_fields_all': [13, 14],
        'custom_fields_any': [15, 16],
        'custom_fields_none': [17, 18],
        'has_custom_fields': false,
        'custom_fields_query': '[13,"exact","paid"]',
        'shared_by_user': 19,
        'mime_type': 'application/pdf',
      };

      expect(filter.toJson(), json);
      expect(DocumentFilter.fromJson(json), filter);
      expect(
        DocumentFilter.fromJson(
          jsonDecode(jsonEncode(filter)) as Map<String, dynamic>,
        ),
        filter,
      );
      expect(filter.toQueryParameters(), {
        'document_type__id__in': '1,2',
        'correspondent__isnull': '1',
        'storage_path__id__none': '3,4',
        'archive_serial_number': 0,
        'tags__id__all': '5,6',
        'tags__id__none': '7',
        'ordering': 'correspondent__name',
        'page': 2,
        'page_size': 50,
        'title_search': 'invoice',
        'query': 'added:[-2 week to now],modified:[-3 month to now]',
        'created__date__gt': '2023-12-31',
        'created__date__lt': '2025-01-01',
        'owner__id': '8',
        'more_like_id': 9,
        'fields': 'id,title',
        'id__in': '11,12',
        'has_duplicates': false,
        'content__icontains': 'receipt',
        'is_in_inbox': 'false',
        'created__year': 2024,
        'created__month': 2,
        'created__day': 29,
        'custom_fields__icontains': 'paid',
        'custom_fields__id__all': '13,14',
        'custom_fields__id__in': '15,16',
        'custom_fields__id__none': '17,18',
        'has_custom_fields': false,
        'custom_field_query': '[13,"exact","paid"]',
        'shared_by__id': 19,
        'mime_type': 'application/pdf',
      });
    });

    test('rejects invalid nested query data', () {
      expect(
        () => DocumentFilter.fromJson({
          'created': {'type': 'unknown'},
        }),
        throwsUnimplementedError,
      );
      expect(
        () => DocumentFilter.fromJson({
          'archive_serial_number': {'runtimeType': 'equals'},
        }),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('DocumentFilter query parameters', () {
    test('omits empty lists, empty search and nullable sort', () {
      const filter = DocumentFilter(
        sortField: null,
        query: TextQuery.title(''),
        fields: [],
        documentIds: [],
        customFieldsAll: [],
        customFieldsAny: [],
        customFieldsNone: [],
      );
      expect(filter.toQueryParameters(), {'page': 1, 'page_size': 25});
      expect(filter.appliedFiltersCount, 0);
    });

    test('serializes every sort field in both directions', () {
      for (final (field, name) in <(SortField, String)>[
        (SortField.archiveSerialNumber, 'archive_serial_number'),
        (SortField.correspondentName, 'correspondent__name'),
        (SortField.title, 'title'),
        (SortField.documentType, 'document_type__name'),
        (SortField.created, 'created'),
        (SortField.added, 'added'),
        (SortField.modified, 'modified'),
        (SortField.score, 'score'),
      ]) {
        expect(
          DocumentFilter(
            sortField: field,
            sortOrder: SortOrder.ascending,
          ).toQueryParameters()['ordering'],
          name,
        );
        expect(
          DocumentFilter(
            sortField: field,
            sortOrder: SortOrder.descending,
          ).toQueryParameters()['ordering'],
          '-$name',
        );
      }
    });

    test('combines multiple relative dates with extended text', () {
      const filter = DocumentFilter(
        added: RelativeDateRangeQuery(1, DateRangeUnit.day),
        created: RelativeDateRangeQuery(2, DateRangeUnit.week),
        modified: RelativeDateRangeQuery(3, DateRangeUnit.year),
        query: TextQuery.extended('invoice'),
      );
      expect(
        filter.toQueryParameters()['query'],
        [
          'added:[-1 day to now]',
          'created:[-2 week to now]',
          'modified:[-3 year to now]',
          'invoice',
        ].join(','),
      );
      expect(filter.forceExtendedQuery, isTrue);
    });

    test('requires extended query only for relative date ranges', () {
      expect(const DocumentFilter().forceExtendedQuery, isFalse);
      expect(
        DocumentFilter(
          created: AbsoluteDateRangeQuery(after: DateTime(2024)),
        ).forceExtendedQuery,
        isFalse,
      );
      for (final filter in [
        const DocumentFilter(added: RelativeDateRangeQuery()),
        const DocumentFilter(created: RelativeDateRangeQuery()),
        const DocumentFilter(modified: RelativeDateRangeQuery()),
      ]) {
        expect(filter.forceExtendedQuery, isTrue);
      }
    });
  });

  group('DocumentFilter applied filter count', () {
    test('counts each independent filter, including false and zero', () {
      final filters = <DocumentFilter>[
        const DocumentFilter(documentType: IdQueryParameter.anyAssigned()),
        const DocumentFilter(correspondent: IdQueryParameter.notAssigned()),
        DocumentFilter(storagePath: IdQueryParameter.single(id: 1)),
        DocumentFilter(archiveSerialNumber: AsnQueryParameter.equals(value: 0)),
        const DocumentFilter(owner: IdQueryParameter.include(ids: [1, 2])),
        const DocumentFilter(added: RelativeDateRangeQuery()),
        DocumentFilter(created: AbsoluteDateRangeQuery(after: DateTime(2024))),
        const DocumentFilter(modified: RelativeDateRangeQuery()),
        const DocumentFilter(query: TextQuery.title('invoice')),
        const DocumentFilter(hasDuplicates: false),
        const DocumentFilter(contentContains: 'receipt'),
        const DocumentFilter(isInInbox: false),
        const DocumentFilter(createdYear: 2024),
        const DocumentFilter(createdMonth: 2),
        const DocumentFilter(createdDay: 29),
        const DocumentFilter(customFieldValue: 'paid'),
        const DocumentFilter(customFieldsAll: [1, 2]),
        const DocumentFilter(customFieldsAny: [1, 2]),
        const DocumentFilter(customFieldsNone: [1, 2]),
        const DocumentFilter(hasCustomFields: false),
        const DocumentFilter(customFieldsQuery: '[1,"exact","x"]'),
        const DocumentFilter(sharedByUser: 0),
        const DocumentFilter(mimeType: 'application/pdf'),
      ];
      for (final filter in filters) {
        expect(filter.appliedFiltersCount, 1, reason: filter.toString());
      }
    });

    test('counts selected tags independently of other filter groups', () {
      expect(
        const DocumentFilter(tags: TagsQuery.notAssigned()).appliedFiltersCount,
        1,
      );
      expect(
        const DocumentFilter(
          tags: TagsQuery.anyAssigned(tagIds: [1, 2]),
        ).appliedFiltersCount,
        2,
      );
      expect(
        const DocumentFilter(
          tags: TagsQuery.ids(include: [1, 2], exclude: [3]),
          isInInbox: false,
          query: TextQuery.title('invoice'),
        ).appliedFiltersCount,
        5,
      );
    });

    test('does not count presentation and pagination options', () {
      const filter = DocumentFilter(
        selectedView: 1,
        moreLike: 2,
        documentIds: [3, 4],
        fields: ['id'],
        sortField: SortField.title,
        sortOrder: SortOrder.ascending,
        page: 2,
        pageSize: 10,
      );
      expect(filter.appliedFiltersCount, 0);
    });
  });
}
