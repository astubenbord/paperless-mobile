// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:paperless_mobile/api/models/display_mode_enum.dart';
import 'package:paperless_mobile/api/models/icon_enum.dart';
import 'package:paperless_mobile/api/models/saved_view_filter_rule_request.dart';
import 'package:paperless_mobile/api/models/request/set_permissions.dart';

part 'saved_view_request.freezed.dart';
part 'saved_view_request.g.dart';

@Freezed(toJson: true, fromJson: false)
abstract class SavedViewRequest with _$SavedViewRequest {
  factory SavedViewRequest({
    required String name,
    @JsonKey(includeToJson: false) bool? showOnDashboard,
    @JsonKey(includeToJson: false) bool? showInSidebar,
    @Default(IconEnum.funnel) IconEnum? icon,
    String? sortField,
    @JsonKey(includeIfNull: false) bool? sortReverse,
    required List<SavedViewFilterRuleRequest> filterRules,
    // minimum: 1
    // maximum: 2147483647
    int? pageSize,
    DisplayModeEnum? displayMode,
    List<String>? displayFields,
    int? owner,
    required SetPermissions setPermissions,
  }) = _SavedViewRequest;
}
