import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:paperless_mobile/api/models/display_mode_enum.dart';
import 'package:paperless_mobile/api/models/document_permissions.dart';
import 'package:paperless_mobile/api/models/icon_enum.dart';
import 'package:paperless_mobile/api/models/rule_type_enum.dart';
import 'package:paperless_mobile/api/models/saved_view_filter_rule.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';

part 'saved_view.freezed.dart';
part 'saved_view.g.dart';

@Freezed(toJson: false, fromJson: true)
abstract class SavedView with _$SavedView {
  factory SavedView({
    required int id,
    required String name,
    IconEnum? icon,
    String? sortField,
    bool? sortReverse,
    required List<SavedViewFilterRule> filterRules,
    // minimum: 1
    // maximum: 2147483647
    int? pageSize,
    DisplayModeEnum? displayMode,
    List<String>? displayFields,
    int? owner,
    DocumentPermissions? permissions,
    bool? userCanChange,
    bool? showOnDashboard,
    bool? showInSidebar,
  }) = _SavedView;

  factory SavedView.fromJson(Map<String, dynamic> json) {
    final rules = json['filter_rules'];
    if (rules is List) {
      final knownTypes = RuleTypeEnum.values.map((type) => type.value).toSet();
      json = {
        ...json,
        'filter_rules': rules.where((rule) {
          if (rule is Map && rule['rule_type'] is int) {
            final type = rule['rule_type'] as int;
            if (!knownTypes.contains(type)) {
              logger.fw(
                'Ignoring unknown filter rule type #$type in saved view ${json['id']}',
                className: 'SavedView',
                methodName: 'fromJson',
              );
              return false;
            }
          }
          return true;
        }).toList(),
      };
    }
    return _$SavedViewFromJson(json);
  }
}
