import 'package:collection/collection.dart';
import 'package:paperless_mobile/api/paperless_api.dart';

extension SavedViewExtension on SavedView {
  DocumentFilter toDocumentFilter() {
    return filterRules.fold(
      DocumentFilter(
        sortOrder: (sortReverse ?? false)
            ? SortOrder.descending
            : SortOrder.ascending,
        sortField: SortField.values.firstWhereOrNull(
          (e) => e.value == sortField,
        ),
        selectedView: id,
      ),
      (filter, filterRule) => filterRule.applyToFilter(filter),
    );
  }

  bool isVisibleOnDashboard(UiSettingsViewSettingsSavedViews? settings) {
    final visibleIds = settings?.dashboardViewsVisibleIds;
    if (visibleIds != null) {
      return visibleIds.contains(id);
    }
    return showOnDashboard ?? false;
  }

  bool isVisibleInSidebar(UiSettingsViewSettingsSavedViews? settings) {
    final visibleIds = settings?.sidebarViewsVisibleIds;
    if (visibleIds != null) {
      return visibleIds.contains(id);
    }
    return showInSidebar ?? false;
  }

  SavedViewRequest toRequest() {
    return SavedViewRequest(
      name: name,
      icon: icon ?? IconEnum.funnel,
      filterRules: filterRules
          .map(
            (e) => SavedViewFilterRuleRequest(
              ruleType: e.ruleType,
              value: e.value,
            ),
          )
          .toList(),
      sortField: sortField,
      sortReverse: sortReverse,
      pageSize: pageSize,
      displayMode: displayMode,
      displayFields: displayFields,
      owner: owner,
      setPermissions: SetPermissions(
        view: SetPermissionsScope(
          users: permissions?.view?.users ?? const [],
          groups: permissions?.view?.groups ?? const [],
        ),
        change: SetPermissionsScope(
          users: permissions?.change?.users ?? const [],
          groups: permissions?.change?.groups ?? const [],
        ),
      ),
    );
  }
}
