import 'package:dio/dio.dart';
import 'package:paperless_mobile/api/models/models.dart';
import 'package:paperless_mobile/api/modules/base_crud_api_impl_mixin.dart';
import 'package:paperless_mobile/api/modules/crud_api.dart';

abstract class PaperlessSavedViewsApi
    extends
        CrudApi<
          SavedView,
          SavedViewRequest,
          PatchedSavedViewRequest,
          GetFilterOptions
        > {}

class PaperlessSavedViewsApiImpl extends PaperlessSavedViewsApi
    with
        BaseCrudApiImplMixin<
          SavedView,
          SavedViewRequest,
          PatchedSavedViewRequest,
          GetFilterOptions
        > {
  @override
  final Dio client;

  PaperlessSavedViewsApiImpl(this.client);

  @override
  String get path => "/api/saved_views";
  @override
  GetFilterOptions defaultFilterOptions = const GetFilterOptions();

  @override
  SavedView parse(Map<String, dynamic> json) => SavedView.fromJson(json);

  @override
  ErrorCode get createErrorCode => ErrorCode.createSavedViewError;
  @override
  ErrorCode get deleteErrorCode => ErrorCode.deleteSavedViewError;
  @override
  ErrorCode get getErrorCode => ErrorCode.loadSavedViewsError;
  @override
  ErrorCode get listErrorCode => ErrorCode.loadSavedViewsError;
  @override
  ErrorCode get patchErrorCode => ErrorCode.updateSavedViewError;
  @override
  ErrorCode get putErrorCode => ErrorCode.updateSavedViewError;

  @override
  Future<SavedView> create(SavedViewRequest item) async {
    final view = await super.create(item);
    await _updateVisibility(
      view.id,
      showOnDashboard: item.showOnDashboard,
      showInSidebar: item.showInSidebar,
    );
    return view;
  }

  @override
  Future<SavedView> put(int id, SavedViewRequest item) async {
    final view = await super.put(id, item);
    await _updateVisibility(
      view.id,
      showOnDashboard: item.showOnDashboard,
      showInSidebar: item.showInSidebar,
    );
    return view;
  }

  @override
  Future<SavedView> patch(int id, PatchedSavedViewRequest item) async {
    final view = await super.patch(id, item);
    await _updateVisibility(
      view.id,
      showOnDashboard: item.showOnDashboard?.value,
      showInSidebar: item.showInSidebar?.value,
    );
    return view;
  }

  @override
  Future<int> delete(int id) async {
    final deletedId = await super.delete(id);
    await _updateVisibility(id, remove: true);
    return deletedId;
  }

  Future<void> _updateVisibility(
    int id, {
    bool? showOnDashboard,
    bool? showInSidebar,
    bool remove = false,
  }) async {
    if (showOnDashboard == null && showInSidebar == null && !remove) return;

    final response = await client.get<Map<String, dynamic>>(
      '/api/ui_settings/',
    );
    if (response.data == null) {
      return;
    }
    final currentSettings = _copyMap(response.data?['settings']);
    final savedViews = _copyMap(currentSettings['saved_views']);
    final dashboardIds = _parseIds(savedViews['dashboard_views_visible_ids']);
    final sidebarIds = _parseIds(savedViews['sidebar_views_visible_ids']);
    final dashboardSortOrder = _parseOrderedIds(
      savedViews['dashboard_views_sort_order'],
    );
    final sidebarSortOrder = _parseOrderedIds(
      savedViews['sidebar_views_sort_order'],
    );
    var changed = false;

    if (showOnDashboard != null) {
      changed = _setVisibility(dashboardIds, id, showOnDashboard) || changed;
      savedViews['dashboard_views_visible_ids'] = dashboardIds.toList()..sort();
    }
    if (showInSidebar != null) {
      changed = _setVisibility(sidebarIds, id, showInSidebar) || changed;
      savedViews['sidebar_views_visible_ids'] = sidebarIds.toList()..sort();
    }
    if (remove) {
      changed = dashboardIds.remove(id) || changed;
      changed = sidebarIds.remove(id) || changed;
      final removedDashboardOrder = dashboardSortOrder.remove(id);
      final removedSidebarOrder = sidebarSortOrder.remove(id);
      changed = removedDashboardOrder || removedSidebarOrder || changed;
      if (savedViews.containsKey('dashboard_views_visible_ids')) {
        savedViews['dashboard_views_visible_ids'] = dashboardIds.toList()
          ..sort();
      }
      if (savedViews.containsKey('sidebar_views_visible_ids')) {
        savedViews['sidebar_views_visible_ids'] = sidebarIds.toList()..sort();
      }
      if (removedDashboardOrder) {
        savedViews['dashboard_views_sort_order'] = dashboardSortOrder;
      }
      if (removedSidebarOrder) {
        savedViews['sidebar_views_sort_order'] = sidebarSortOrder;
      }
    }

    if (changed) {
      currentSettings['saved_views'] = savedViews;
      await client.post(
        '/api/ui_settings/',
        data: {'settings': currentSettings},
      );
    }
  }

  static bool _setVisibility(Set<int> ids, int id, bool visible) {
    return visible ? ids.add(id) : ids.remove(id);
  }

  static Set<int> _parseIds(dynamic value) {
    if (value is! List) return {};
    return value.map((id) => int.tryParse('$id')).whereType<int>().toSet();
  }

  static List<int> _parseOrderedIds(dynamic value) {
    if (value is! List) return [];
    return value.map((id) => int.tryParse('$id')).whereType<int>().toList();
  }

  static Map<String, dynamic> _copyMap(dynamic value) {
    if (value is! Map) return {};
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
}
