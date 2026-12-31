import 'dart:async';

import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/bloc/connectivity_cubit.dart';
import 'package:paperless_mobile/core/repository/document_repository.dart';
import 'package:paperless_mobile/core/service/connectivity_status_service.dart';
import 'package:paperless_mobile/core/store/slices/local_user_account.dart';
import 'package:paperless_mobile/core/store/slices/user_profile.dart';
import 'package:paperless_mobile/features/document_details/view/widgets/document_meta_data_widget.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class _FakeConnectivityService extends Fake
    implements ConnectivityStatusService {}

class _FakeDocumentRepository extends Fake implements DocumentRepository {
  final response = Completer<int?>();

  @override
  Query<Metadata> getMetaDataQuery(int id) => Query<Metadata>(
    key: 'test_metadata/$id',
    queryFn: () async => Metadata(
      mediaFilename: 'file.pdf',
      originalChecksum: 'checksum',
      originalMimeType: 'application/pdf',
    ),
  );

  @override
  Mutation<int?, AssignAsnRequest> assignAsnMutation(int documentId) =>
      Mutation<int?, AssignAsnRequest>(
        key: 'test_assign_asn/$documentId',
        mutationFn: (_) => response.future,
      );
}

void main() {
  testWidgets('saving reports success when the ASN changes while pending', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository();
    final document = ValueNotifier(Document(id: 1));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DocumentRepository>.value(value: repository),
          BlocProvider(
            create: (_) => ConnectivityCubit(_FakeConnectivityService()),
          ),
          Provider.value(
            value: LocalUserAccount(
              appUserId: 'test',
              serverUrl: 'https://example.com',
              apiVersion: 9,
              profile: UserProfile(
                profile: Profile(),
                uiSettings: UiSettingsView(
                  user: UiSettingsViewUser(id: 1, username: 'test'),
                  permissions: ['change_document'],
                ),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: document,
              builder: (context, value, _) => CustomScrollView(
                slivers: [
                  DocumentMetaDataWidget(document: value, itemSpacing: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '42');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    // The repository updates the document optimistically, before the response.
    document.value = document.value.copyWith(archiveSerialNumber: 42);
    await tester.pump();
    repository.response.complete(42);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('42'), findsOneWidget);
    expect(
      find.text(
        S.of(tester.element(find.byType(Scaffold)))!.archiveSerialNumberUpdated,
      ),
      findsOneWidget,
    );

    // Let the query cache's cleanup timer run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
  });
}
