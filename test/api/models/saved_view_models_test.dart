import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:paperless_mobile/api/extensions/document_filter_extensions.dart';
import 'package:paperless_mobile/api/models/models.dart';
import 'package:paperless_mobile/api/utils/patched_value.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';
import 'package:paperless_mobile/features/saved_view/view/saved_view_icon_mapper.dart';

void main() {
  setUpAll(() {
    logger = Logger(level: Level.off);
  });

  group('SavedView v10 schema', () {
    test('parses required permissions and userCanChange', () {
      final savedView = SavedView.fromJson({
        'id': 1,
        'name': 'Invoices',
        'icon': 'bank',
        'filter_rules': [],
        'permissions': <String, dynamic>{},
        'user_can_change': true,
      });

      expect(savedView.permissions, isNotNull);
      expect(savedView.icon, IconEnum.bank);
      expect(savedView.userCanChange, isTrue);
    });

    test('drops unknown rule types without changing the input', () {
      final rules = [
        {'rule_type': 48, 'value': 'title'},
        {'rule_type': 999, 'value': 'future'},
        {'rule_type': 49, 'value': 'text'},
        {'rule_type': 50, 'value': 'true'},
      ];
      final json = {
        'id': 1,
        'name': 'Invoices',
        'filter_rules': rules,
        'permissions': <String, dynamic>{},
      };

      final savedView = SavedView.fromJson(json);

      expect(savedView.filterRules.map((rule) => rule.ruleType), [
        RuleTypeEnum.simpleTitleSearch,
        RuleTypeEnum.simpleTextSearch,
        RuleTypeEnum.hasDuplicates,
      ]);
      expect(rules, hasLength(4));
      expect(json['filter_rules'], same(rules));
    });

    test('accepts a view with only unknown rule types', () {
      final savedView = SavedView.fromJson({
        'id': 2,
        'name': 'Future',
        'filter_rules': [
          {'rule_type': 999, 'value': 'future'},
        ],
        'permissions': <String, dynamic>{},
      });

      expect(savedView.filterRules, isEmpty);
    });

    test('rejects malformed rules instead of silently dropping them', () {
      expect(
        () => SavedView.fromJson({
          'id': 1,
          'name': 'Invoices',
          'filter_rules': [
            {'rule_type': null},
          ],
          'permissions': <String, dynamic>{},
        }),
        throwsArgumentError,
      );
    });

    test('does not send visibility settings in create/update requests', () {
      final request = SavedViewRequest(
        name: 'Invoices',
        showOnDashboard: true,
        showInSidebar: false,
        filterRules: [],
        setPermissions: SetPermissions(view: null, change: null),
      );

      final json = request.toJson();

      expect(json['name'], 'Invoices');
      expect(json['icon'], 'funnel');
      expect(json, isNot(contains('show_on_dashboard')));
      expect(json, isNot(contains('show_in_sidebar')));
    });

    test('does not send visibility settings in partial update requests', () {
      final request = PatchedSavedViewRequest(
        icon: const PatchedValue(IconEnum.bank),
        showOnDashboard: const PatchedValue(true),
        showInSidebar: const PatchedValue(false),
      );

      final json = request.toJson();

      expect(json['icon'], 'bank');
      expect(json, isNot(contains('show_on_dashboard')));
      expect(json, isNot(contains('show_in_sidebar')));
    });

    test('maps the funnel icon to the Material filter icon', () {
      expect(savedViewMaterialIcon(IconEnum.funnel), Icons.filter_alt);
      expect(savedViewMaterialIcon(null), Icons.filter_alt);
    });

    test('keeps the selected icon when converting a document filter', () {
      final request = const DocumentFilter().toSavedViewRequest(
        name: 'Invoices',
        icon: IconEnum.bank,
        showInSidebar: false,
        showOnDashboard: false,
        setPermissions: SetPermissions(view: null, change: null),
      );

      expect(request.icon, IconEnum.bank);
    });
  });
}
