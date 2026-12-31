import 'package:paperless_mobile/api/extensions/filter_rule_extension.dart';
import 'package:paperless_mobile/api/models/models.dart';

extension SavedViewRequestExtensions on DocumentFilter {
  SavedViewRequest toSavedViewRequest({
    required String name,
    required IconEnum icon,
    required bool showInSidebar,
    required bool showOnDashboard,
    required SetPermissions setPermissions,
  }) {
    return SavedViewRequest(
      name: name,
      filterRules: toFilterRules()
          .map(
            (e) => SavedViewFilterRuleRequest(
              ruleType: RuleTypeEnum.values.firstWhere(
                (element) => element == e.ruleType,
              ),
              value: e.value,
            ),
          )
          .toList(),
      sortField: sortField?.value,
      icon: icon,
      showInSidebar: showInSidebar,
      showOnDashboard: showOnDashboard,
      setPermissions: setPermissions,
      sortReverse: sortOrder == SortOrder.descending,
    );
  }
}

extension DocumentFilterOptionsConverter on DocumentFilter {
  DocumentFilterOptions toDocumentFilterOptions() {
    return DocumentFilterOptions.fromJson(toQueryParameters());
  }
}
