import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/features/documents/view/widgets/document_filter_button.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';

void main() {
  testWidgets('shows separate filter and reset actions only when needed', (
    tester,
  ) async {
    var opens = 0;
    var resets = 0;

    Widget buildButton({
      required bool canReset,
      required bool showExtended,
      required int filterCount,
    }) {
      return MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: Scaffold(
          floatingActionButton: DocumentFilterButton(
            canReset: canReset,
            showExtended: showExtended,
            filterCount: filterCount,
            onOpen: () => opens++,
            onReset: () => resets++,
          ),
        ),
      );
    }

    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      buildButton(canReset: false, showExtended: true, filterCount: 0),
    );
    expect(find.byTooltip('Reset filter'), findsNothing);
    expect(find.byType(Badge), findsNothing);
    await tester.tap(find.byTooltip('Filter Documents'));
    expect(opens, 1);
    expect(resets, 0);

    await tester.pumpWidget(
      buildButton(canReset: true, showExtended: true, filterCount: 2),
    );
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.bySemanticsLabel('2 filters set'), findsOneWidget);
    expect(
      tester.getTopRight(find.byTooltip('Filter Documents')).dx,
      lessThan(tester.getTopLeft(find.byTooltip('Reset filter')).dx),
    );
    final badgeOverlap = tester
        .getRect(find.text('2'))
        .intersect(tester.getRect(find.byTooltip('Reset filter')));
    expect(badgeOverlap.isEmpty, isFalse);
    await tester.tapAt(badgeOverlap.center);
    expect(resets, 1);
    expect(opens, 1);
    await tester.tap(find.byTooltip('Filter Documents'));
    expect(opens, 2);

    await tester.pumpWidget(
      buildButton(canReset: true, showExtended: false, filterCount: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('Filter Documents'), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(find.bySemanticsLabel('1 filter set'), findsOneWidget);
    await tester.tap(find.byTooltip('Filter Documents'));
    await tester.tap(find.byTooltip('Reset filter'));
    expect(opens, 3);
    expect(resets, 2);

    await tester.pumpWidget(
      buildButton(canReset: true, showExtended: false, filterCount: 0),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Reset filter'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    semantics.dispose();
  });
}
