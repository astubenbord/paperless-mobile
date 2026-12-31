import 'package:animations/animations.dart';
import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mockito/mockito.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/repository/custom_field_repository.dart';
import 'package:paperless_mobile/features/documents/view/widgets/search/custom_fields_filter_form_field.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';
import 'package:paperless_mobile/features/settings/model/color_scheme_option.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:paperless_mobile/theme.dart';
import 'package:provider/provider.dart';

class _FakeCustomFieldsRepository extends Mock
    implements CustomFieldsRepository {
  @override
  Query<List<CustomField>> getAllQuery({
    GetFilterOptions? filter,
    String? overrideKey,
  }) => Query<List<CustomField>>(
    key: 'custom-fields-filter-widget-test',
    queryFn: () async => [
      CustomField(id: 1, name: 'Submitted at', dataType: DataTypeEnum.date),
      CustomField(id: 2, name: 'Amount', dataType: DataTypeEnum.monetary),
    ],
  );
}

void main() {
  setUpAll(() => logger = Logger(level: Level.off));

  testWidgets(
    'renders custom_field_query chip without clipping floating label and clears it on delete',
    (tester) async {
      final formKey = GlobalKey<FormBuilderState>();

      await tester.pumpWidget(
        Provider<CustomFieldsRepository>.value(
          value: _FakeCustomFieldsRepository(),
          child: MaterialApp(
            theme: buildTheme(
              brightness: Brightness.light,
              preferredColorScheme: ColorSchemeOption.classic,
            ),
            locale: const Locale('en'),
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            home: Scaffold(
              body: FormBuilder(
                key: formKey,
                child: const CustomFieldsFilterFormField(
                  name: 'cf',
                  initialValue: (
                    include: <int>[],
                    exclude: <int>[],
                    hasAny: null,
                    customFieldsQuery: '["Submitted at","exists",false]',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Submitted at: !exists'), findsOneWidget);

      final openContainerRect = tester.getRect(
        find.byType(OpenContainer<CustomFieldsSelection>),
      );
      final labelRect = tester.getRect(find.text('Custom Fields'));
      expect(
        labelRect.top,
        greaterThanOrEqualTo(openContainerRect.top),
        reason: 'Floating label must stay inside OpenContainer bounds',
      );

      final chip = tester.widget<InputChip>(find.byType(InputChip));
      chip.onDeleted!.call();
      await tester.pumpAndSettle();

      final val =
          formKey.currentState!.fields['cf']!.value as CustomFieldsSelection;
      expect(val.customFieldsQuery, isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 5));
    },
  );
}
