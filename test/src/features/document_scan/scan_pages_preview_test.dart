import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/features/document_scan/view/widgets/scan_pages_preview.dart';

void main() {
  // The files don't need to exist: missing pages show a placeholder icon.
  final pages = [for (var i = 1; i <= 3; i++) File('page_$i.png')];

  Future<void> pumpPreview(WidgetTester tester, {int initialPage = 0}) {
    return tester.pumpWidget(
      MaterialApp(
        home: ScanPagesPreview(pages: pages, initialPage: initialPage),
      ),
    );
  }

  group('ScanPagesPreview (#716)', () {
    testWidgets('opens at the tapped page', (tester) async {
      await pumpPreview(tester, initialPage: 1);
      await tester.pumpAndSettle();

      expect(find.text('2 / 3'), findsOneWidget);
    });

    testWidgets('swipes to the next and previous page', (tester) async {
      await pumpPreview(tester, initialPage: 1);
      await tester.pumpAndSettle();

      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);

      await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
    });

    testWidgets('does not turn the page while zoomed in', (tester) async {
      await pumpPreview(tester);
      await tester.pumpAndSettle();

      // Pinch to zoom in on the first page.
      final center = tester.getCenter(find.byType(PageView));
      final finger1 = await tester.startGesture(center - const Offset(20, 0));
      final finger2 = await tester.startGesture(center + const Offset(20, 0));
      for (var step = 1; step <= 10; step++) {
        await finger1.moveTo(center - Offset(20.0 + step * 10, 0));
        await finger2.moveTo(center + Offset(20.0 + step * 10, 0));
        await tester.pump();
      }
      await finger1.up();
      await finger2.up();
      await tester.pumpAndSettle();

      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);
    });
  });
}
