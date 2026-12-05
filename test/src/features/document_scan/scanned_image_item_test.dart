import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:paperless_mobile/core/service/connectivity_status_service.dart';
import 'package:paperless_mobile/core/store/local_store.dart';
import 'package:paperless_mobile/features/document_scan/model/document_scan.dart';
import 'package:paperless_mobile/features/document_scan/view/widgets/scanned_image_item.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class _MemoryStorage implements Storage {
  final _values = <String, dynamic>{};

  @override
  dynamic read(String key) => _values[key];

  @override
  Future<void> write(String key, dynamic value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<void> clear() async => _values.clear();

  @override
  Future<void> close() async {}
}

void main() {
  setUpAll(() => HydratedBloc.storage = _MemoryStorage());

  Future<void> pumpItem(
    WidgetTester tester, {
    required Locale locale,
    required double width,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ConnectivityStatusService>.value(
            value: ConnectivityStatusServiceMock(true),
          ),
          BlocProvider<LocalStore>(
            create: (_) => LocalStore(locale.languageCode),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ScannedImageItem(
                documentScan: DocumentScan(
                  id: 'scan',
                  directoryPath: '/nonexistent',
                  createdAt: DateTime(2026, 12, 5),
                ),
                defaultTitle: 'Scan',
                onDelete: () {},
                onEdit: () {},
                onPreview: () {},
                onExport: () {},
                onUpload: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Regression test: with long labels (e.g. French "Charger le document") on a
  // phone-sized screen, the upload button used to overflow off screen.
  for (final locale in const [Locale('fr'), Locale('de'), Locale('en')]) {
    testWidgets('scan card actions fit on a 360 dp wide screen ($locale)', (
      tester,
    ) async {
      await pumpItem(tester, locale: locale, width: 360);
      expect(tester.takeException(), isNull);

      final context = tester.element(find.byType(ScannedImageItem));
      for (final label in [
        S.of(context)!.previewScan,
        S.of(context)!.export,
        S.of(context)!.upload,
      ]) {
        final rect = tester.getRect(find.text(label));
        expect(
          rect.right,
          lessThanOrEqualTo(360),
          reason: '"$label" must be fully visible',
        );
      }
    });
  }
}
