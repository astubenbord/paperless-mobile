import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:paperless_mobile/api/models/query_parameters/asn_query_parameter.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';

void main() {
  setUpAll(() => logger = Logger(level: Level.off));

  test('serializes every ASN comparison using API parameter names', () {
    final cases = <(AsnQueryParameter, String, Object)>[
      (AsnQueryParameter.equals(value: 12), 'archive_serial_number', 12),
      (
        AsnQueryParameter.greaterThan(value: 15),
        'archive_serial_number__gt',
        15,
      ),
      (AsnQueryParameter.lessThan(value: 15), 'archive_serial_number__lt', 15),
      (AsnQueryParameter.empty(), 'archive_serial_number__isnull', true),
      (AsnQueryParameter.notEmpty(), 'archive_serial_number__isnull', false),
    ];
    for (final (asn, key, value) in cases) {
      final filter = DocumentFilter(archiveSerialNumber: asn);
      expect(filter.toQueryParameters(), containsPair(key, value));
      expect(
        filter.toDocumentFilterOptions().toJson(),
        containsPair(key, value),
      );
      expect(DocumentFilter.fromJson(filter.toJson()), filter);
    }
  });

  test('maps missing saved view rules to API parameters and back', () {
    final rules = <RuleTypeEnum, String>{
      RuleTypeEnum.contentContains: 'invoice',
      RuleTypeEnum.isInInbox: 'false',
      RuleTypeEnum.createdYearIs: '2024',
      RuleTypeEnum.createdMonthIs: '2',
      RuleTypeEnum.createdDayIs: '29',
      RuleTypeEnum.hasCustomFieldValue: 'paid',
      RuleTypeEnum.hasCustomFields: '1,2',
      RuleTypeEnum.hasCustomFieldIn: '3,4',
      RuleTypeEnum.doesNotHaveCustomFieldIn: '5,6',
      RuleTypeEnum.doesNotHaveCustomField: 'false',
      RuleTypeEnum.customFieldsQuery: '[1,"exact","x"]',
      RuleTypeEnum.isSharedByMe: '7',
      RuleTypeEnum.mimeTypeIs: 'application/pdf',
      RuleTypeEnum.hasDuplicates: 'false',
    };
    final filter = rules.entries.fold(
      const DocumentFilter(),
      (filter, entry) => SavedViewFilterRule(
        ruleType: entry.key,
        value: entry.value,
      ).applyToFilter(filter),
    );

    expect(
      filter.toQueryParameters(),
      containsPair('content__icontains', 'invoice'),
    );
    expect(filter.toQueryParameters(), containsPair('is_in_inbox', 'false'));
    expect(filter.toQueryParameters(), containsPair('created__year', 2024));
    expect(filter.toQueryParameters(), containsPair('created__month', 2));
    expect(filter.toQueryParameters(), containsPair('created__day', 29));
    expect(
      filter.toQueryParameters(),
      containsPair('custom_fields__icontains', 'paid'),
    );
    expect(
      filter.toQueryParameters(),
      containsPair('custom_fields__id__all', '1,2'),
    );
    expect(
      filter.toQueryParameters(),
      containsPair('custom_fields__id__in', '3,4'),
    );
    expect(
      filter.toQueryParameters(),
      containsPair('custom_fields__id__none', '5,6'),
    );
    expect(
      filter.toQueryParameters(),
      containsPair('has_custom_fields', false),
    );
    expect(
      filter.toQueryParameters(),
      containsPair('custom_field_query', '[1,"exact","x"]'),
    );
    expect(filter.toQueryParameters(), containsPair('shared_by__id', 7));
    expect(
      filter.toQueryParameters(),
      containsPair('mime_type', 'application/pdf'),
    );
    expect(filter.toQueryParameters(), containsPair('has_duplicates', false));
    expect({
      for (final rule in filter.toFilterRules()) rule.ruleType: rule.value,
    }, equals(rules));
    expect(filter.appliedFiltersCount, rules.length);
    expect(DocumentFilter.fromJson(filter.toJson()), filter);
  });

  test('date bounds preserve inclusive and exclusive saved view semantics', () {
    DocumentFilter apply(
      RuleTypeEnum type,
      String value,
      DocumentFilter filter,
    ) =>
        SavedViewFilterRule(ruleType: type, value: value).applyToFilter(filter);
    var filter = apply(
      RuleTypeEnum.modifiedAfter,
      '2024-01-01',
      apply(
        RuleTypeEnum.addedTo,
        '2024-02-29',
        apply(RuleTypeEnum.createdFrom, '2024-01-01', const DocumentFilter()),
      ),
    );
    filter = apply(RuleTypeEnum.addedFrom, '2024-02-01', filter);
    filter = apply(RuleTypeEnum.createdTo, '2024-12-31', filter);
    final params = filter.toQueryParameters();
    expect(params['created__date__gt'], '2023-12-31');
    expect(params['created__date__lt'], '2025-01-01');
    expect(params['added__date__gt'], '2024-01-31');
    expect(params['added__date__lt'], '2024-03-01');
    expect(params['modified__date__gt'], '2024-01-01');
    expect(
      filter.toFilterRules().map((rule) => (rule.ruleType, rule.value)),
      containsAll([
        (RuleTypeEnum.createdFrom, '2024-01-01'),
        (RuleTypeEnum.createdTo, '2024-12-31'),
        (RuleTypeEnum.addedFrom, '2024-02-01'),
        (RuleTypeEnum.addedTo, '2024-02-29'),
        (RuleTypeEnum.modifiedAfter, '2024-01-01'),
      ]),
    );
  });

  test('date bounds use calendar days across daylight saving changes', () {
    final filter =
        [
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.createdFrom,
            value: '2024-04-01',
          ),
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.addedTo,
            value: '2024-10-27',
          ),
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.modifiedAfter,
            value: '2024-03-31',
          ),
        ].fold(
          const DocumentFilter(),
          (filter, rule) => rule.applyToFilter(filter),
        );
    final params = filter.toQueryParameters();
    expect(params['created__date__gt'], '2024-03-31');
    expect(params['added__date__lt'], '2024-10-28');
    expect(params['modified__date__gt'], '2024-03-31');
    expect(
      filter.toFilterRules().map((rule) => (rule.ruleType, rule.value)),
      contains((RuleTypeEnum.modifiedAfter, '2024-03-31')),
    );
  });

  test('preserves existing owner and ASN rules when saving a filter', () {
    final filter =
        [
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.doesNotHaveAsn,
            value: 'false',
          ),
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.doesNotHaveOwner,
            value: 'false',
          ),
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.hasCorrespondentIn,
            value: '1,2',
          ),
        ].fold(
          const DocumentFilter(),
          (filter, rule) => rule.applyToFilter(filter),
        );
    expect(filter.archiveSerialNumber, isA<NotEmptyAsnQueryParameter>());
    expect(filter.owner, isA<AnyAssignedIdQueryParameter>());
    expect(
      {for (final rule in filter.toFilterRules()) rule.ruleType: rule.value},
      {
        RuleTypeEnum.doesNotHaveAsn: 'false',
        RuleTypeEnum.doesNotHaveOwner: 'false',
        RuleTypeEnum.hasCorrespondentIn: '1,2',
      },
    );
  });
}
