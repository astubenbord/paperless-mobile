import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mockito/mockito.dart';
import 'package:paperless_mobile/api/models/query_parameters/asn_query_parameter.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/repository/custom_field_repository.dart';
import 'package:paperless_mobile/core/repository/document_type_repository.dart';
import 'package:paperless_mobile/core/repository/user_repository.dart';
import 'package:paperless_mobile/core/store/slices/local_user_account.dart';
import 'package:paperless_mobile/core/store/slices/user_profile.dart';
import 'package:paperless_mobile/features/documents/view/widgets/search/document_filter_form.dart';
import 'package:paperless_mobile/features/documents/view/widgets/search/permissions_filter_form_field.dart';
import 'package:paperless_mobile/features/documents/view/widgets/search/text_query_form_field.dart';
import 'package:paperless_mobile/features/labels/view/widgets/multi_label_form.dart';
import 'package:paperless_mobile/features/labels/view/widgets/multi_label_form_field.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class _DocumentTypeRepository extends Mock implements DocumentTypeRepository {
  @override
  Query<List<DocumentType>> getAllQuery({
    GetFilterOptions? filter,
    String? overrideKey,
  }) => Query<List<DocumentType>>(
    key: 'form-test-types',
    queryFn: () async => [],
  );
}

class _CustomFieldsRepository extends Mock implements CustomFieldsRepository {
  @override
  Query<List<CustomField>> getAllQuery({
    GetFilterOptions? filter,
    String? overrideKey,
  }) => Query<List<CustomField>>(
    key: 'form-test-custom-fields',
    queryFn: () async => [
      CustomField(id: 1, name: 'Invoice', dataType: DataTypeEnum.string),
      CustomField(id: 3, name: 'Paid', dataType: DataTypeEnum.boolean),
    ],
  );
}

class _UserRepository extends Mock implements UserRepository {
  @override
  Query<List<User>> getAllQuery([UserFilterOptions? options]) =>
      Query<List<User>>(
        key: 'form-test-users',
        queryFn: () async => [
          User(
            id: 1,
            username: 'me',
            inheritedPermissions: const [],
            isMfaEnabled: false,
          ),
          User(
            id: 2,
            username: 'colleague',
            inheritedPermissions: const [],
            isMfaEnabled: false,
          ),
        ],
      );
}

class _SearchApi extends Mock implements PaperlessSearchApi {
  @override
  Future<Iterable<String>> autocomplete(String term, [int limit = 10]) async =>
      [];
}

void main() {
  testWidgets('ASN comparison is applied to the serialized filter', (
    tester,
  ) async {
    logger = Logger(level: Level.off);
    final formKey = GlobalKey<FormBuilderState>();
    const initial = DocumentFilter();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DocumentTypeRepository>.value(
            value: _DocumentTypeRepository(),
          ),
          Provider<UserRepository>.value(value: _UserRepository()),
          Provider<PaperlessSearchApi>.value(value: _SearchApi()),
          Provider.value(
            value: LocalUserAccount(
              appUserId: 'test',
              serverUrl: 'https://example.com',
              apiVersion: 10,
              profile: UserProfile(
                profile: Profile(),
                uiSettings: UiSettingsView(
                  permissions: [],
                  user: UiSettingsViewUser(id: 1, username: 'me'),
                ),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: DocumentFilterForm(formKey: formKey, initialFilter: initial),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ASN').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Equals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Greater than').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '15');
    await tester.pumpAndSettle();

    expect(formKey.currentState!.validate(), isTrue);
    final filter = DocumentFilterForm.assembleFilter(formKey, initial);
    expect(
      filter.archiveSerialNumber,
      AsnQueryParameter.greaterThan(value: 15),
    );
    expect(
      filter.toQueryParameters(),
      containsPair('archive_serial_number__gt', 15),
    );
    expect(filter.toDocumentFilterOptions().archiveSerialNumberGt, 15);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('keeps unrelated filters and edits the visible ones', (
    tester,
  ) async {
    logger = Logger(level: Level.off);
    final formKey = GlobalKey<FormBuilderState>();
    final initial = DocumentFilter(
      createdMonth: 2,
      customFieldsAll: [1],
      customFieldsAny: [9],
      isInInbox: true,
      mimeType: 'application/pdf',
      hasDuplicates: true,
      archiveSerialNumber: AsnQueryParameter.greaterThan(value: 10),
      owner: IdQueryParameter.single(id: 1),
      modified: AbsoluteDateRangeQuery(after: DateTime(2024, 1, 1)),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DocumentTypeRepository>.value(
            value: _DocumentTypeRepository(),
          ),
          Provider<CustomFieldsRepository>.value(
            value: _CustomFieldsRepository(),
          ),
          Provider<UserRepository>.value(value: _UserRepository()),
          Provider.value(
            value: LocalUserAccount(
              appUserId: 'test',
              serverUrl: 'https://example.com',
              apiVersion: 10,
              profile: UserProfile(
                profile: Profile(),
                uiSettings: UiSettingsView(
                  permissions: ['view_customfield', 'view_user'],
                  user: UiSettingsViewUser(id: 1, username: 'me'),
                ),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: DocumentFilterForm(formKey: formKey, initialFilter: initial),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      DocumentFilterForm.assembleFilter(formKey, initial),
      initial,
      reason: 'untouched forms must not drop filters without an editor',
    );

    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Document Type'),
      300,
      scrollable: scrollable,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(MultiLabelFormField<DocumentType>),
        matching: find.byIcon(Icons.description_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byType(MultiLabelForm<DocumentType>),
      findsNothing,
      reason: 'a label field without any options must not open its picker',
    );

    await tester.scrollUntilVisible(
      find.text('Custom Fields'),
      300,
      scrollable: scrollable,
    );
    await tester.tap(find.byIcon(Icons.dashboard_customize_outlined));
    await tester.pumpAndSettle();
    Finder tile(String name) =>
        find.descendant(of: find.byType(ListTile), matching: find.text(name));
    // "Invoice" was included: one more tap excludes it. "Paid" gets included.
    await tester.tap(tile('Invoice'));
    await tester.tap(tile('Paid'));
    await tester.tap(find.byIcon(Icons.done));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Shared by me'),
      300,
      scrollable: scrollable,
    );
    await tester.tap(find.text('Shared by me'));
    await tester.pumpAndSettle();

    final fields = formKey.currentState!.fields;
    fields[DocumentFilterForm.fkQuery]!.didChange((
      query: initial.query,
      asn: AsnQueryParameter.empty(),
      mimeType: null,
      hasDuplicates: false,
    ));
    await tester.pumpAndSettle();

    final result = DocumentFilterForm.assembleFilter(formKey, initial);
    expect(result.mimeType, isNull);
    expect(result.hasDuplicates, isFalse);
    expect(result.archiveSerialNumber, AsnQueryParameter.empty());
    expect(result.customFieldsAll, [3]);
    expect(result.customFieldsNone, [1]);
    expect(result.customFieldsAny, [9]);
    expect(result.owner, const IdQueryParameter.unset());
    expect(result.sharedByUser, 1);
    expect(result.createdMonth, 2);
    expect(result.isInInbox, isTrue);
    expect(result.modified, initial.modified);

    final PermissionsFilter permissions =
        fields[DocumentFilterForm.fkPermissions]!.value;
    expect(permissions.sharedByUser, 1);

    await tester.scrollUntilVisible(
      find.text('Custom Fields'),
      -300,
      scrollable: scrollable,
    );
    await tester.tap(find.byIcon(Icons.dashboard_customize_outlined));
    await tester.pumpAndSettle();
    await tester.tap(tile('Invoice'));
    await tester.tap(tile('Paid'));
    await tester.tap(tile('Paid'));
    await tester.tap(find.byIcon(Icons.done));
    await tester.pumpAndSettle();
    final cleared = DocumentFilterForm.assembleFilter(formKey, initial);
    expect(cleared.customFieldsAll, isNull);
    expect(cleared.customFieldsNone, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('preserves filters hidden by permissions', (tester) async {
    final formKey = GlobalKey<FormBuilderState>();
    final initial = DocumentFilter(
      correspondent: IdQueryParameter.single(id: 1),
      storagePath: IdQueryParameter.single(id: 2),
      tags: const TagsQuery.ids(include: [3]),
      customFieldsAll: [4],
      customFieldsNone: [5],
      hasCustomFields: true,
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DocumentTypeRepository>.value(
            value: _DocumentTypeRepository(),
          ),
          Provider<UserRepository>.value(value: _UserRepository()),
          Provider.value(
            value: LocalUserAccount(
              appUserId: 'test',
              serverUrl: 'https://example.com',
              apiVersion: 10,
              profile: UserProfile(
                profile: Profile(),
                uiSettings: UiSettingsView(
                  permissions: [],
                  user: UiSettingsViewUser(id: 1, username: 'me'),
                ),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: DocumentFilterForm(formKey: formKey, initialFilter: initial),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(DocumentFilterForm.assembleFilter(formKey, initial), initial);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('search modes edit their own filters without dropping others', (
    tester,
  ) async {
    final key = GlobalKey<FormBuilderState>();
    await tester.pumpWidget(
      Provider<PaperlessSearchApi>.value(
        value: _SearchApi(),
        child: MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: FormBuilder(
              key: key,
              child: const TextQueryFormField(
                name: 'search',
                onlyExtendedQueryAllowed: false,
                initialValue: (
                  query: TextQuery.titleAndContent('invoice'),
                  asn: null,
                  mimeType: 'application/pdf',
                  hasDuplicates: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    SearchFilters value() => key.currentState!.fields['search']!.value;
    Future<void> mode(String label) async {
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await mode('Title');
    expect(value().query, const TextQuery.title('invoice'));
    await tester.enterText(find.byType(TextField), 'invoice\nreceipt');
    await tester.pumpAndSettle();
    expect(value().query, const TextQuery.title('invoice\nreceipt'));
    expect(tester.widget<TextField>(find.byType(TextField)).maxLines, isNull);
    await tester.enterText(find.byType(TextField), 'invoice');
    await tester.pumpAndSettle();
    await mode('ASN');
    expect(find.byType(InputDecorator), findsOneWidget);
    expect(find.byIcon(Icons.drag_handle), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '42');
    await tester.pumpAndSettle();
    expect(value().asn, AsnQueryParameter.equals(value: 42));
    expect(value().query, const TextQuery.title('invoice'));
    expect(value().mimeType, 'application/pdf');
    expect(value().hasDuplicates, isTrue);

    await tester.tap(find.byTooltip('Equals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Greater than').last);
    await tester.pumpAndSettle();
    expect(find.text('>'), findsOneWidget);
    expect(value().asn, AsnQueryParameter.greaterThan(value: 42));
    await tester.tap(find.byTooltip('Greater than'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Less than').last);
    await tester.pumpAndSettle();
    expect(find.text('<'), findsOneWidget);
    expect(value().asn, AsnQueryParameter.lessThan(value: 42));
    await tester.tap(find.byTooltip('Less than'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Is empty').last);
    await tester.pumpAndSettle();
    expect(value().asn, AsnQueryParameter.empty());
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equals').last);
    await tester.pumpAndSettle();
    expect(value().asn, AsnQueryParameter.equals(value: 42));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '42',
    );
    await tester.tap(find.byTooltip('Equals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Is empty').last);
    await tester.pumpAndSettle();
    await mode('File type');
    await tester.enterText(find.byType(TextField).first, 'image/png');
    await tester.pumpAndSettle();
    expect(value().mimeType, 'image/png');
    await mode('Duplicates');
    expect(find.byType(InputDecorator), findsOneWidget);
    expect(find.text('Exist'), findsOneWidget);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('None').last);
    await tester.pumpAndSettle();
    expect(value().hasDuplicates, isFalse);
    expect(value().asn, AsnQueryParameter.empty());
    expect(value().query, const TextQuery.title('invoice'));
    await tester.tap(find.byTooltip('Duplicates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Any').last);
    await tester.pumpAndSettle();
    expect(value().hasDuplicates, isNull);
    expect(find.text('Any'), findsOneWidget);

    await mode('ASN');
    await tester.tap(find.byTooltip('Is empty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equals').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      '999999999999999999999999999999999',
    );
    await tester.pumpAndSettle();
    expect(key.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid number.'), findsOneWidget);
    await tester.tap(find.byTooltip('Equals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Any').last);
    await tester.pumpAndSettle();
    expect(key.currentState!.validate(), isTrue);
    expect(value().asn, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
