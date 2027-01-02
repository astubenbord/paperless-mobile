import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/features/labels/view/widgets/multi_label_form.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';

void main() {
  for (final allowExclude in [true, false]) {
    testWidgets(
      'option list fills the remaining height (allowExclude: $allowExclude, #684)',
      (tester) async {
        final correspondents = [
          for (var id = 1; id <= 30; id++)
            Correspondent(id: id, name: 'Correspondent $id'),
        ];

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: S.localizationsDelegates,
            supportedLocales: S.supportedLocales,
            home: MultiLabelForm<Correspondent>(
              query: Query<List<Correspondent>>(
                key: 'multi_label_form_test/$allowExclude',
                queryFn: () async => correspondents,
              ),
              idOf: (correspondent) => correspondent.id,
              nameOf: (correspondent) => correspondent.name,
              onSubmit: ({IdQueryParameter? returnValue}) {},
              leadingIcon: const Icon(Icons.person_outline),
              autofocus: false,
              allowExclude: allowExclude,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final screenHeight = tester.getSize(find.byType(Scaffold)).height;
        final list = find.byType(ListView);
        expect(tester.getBottomLeft(list).dy, moreOrLessEquals(screenHeight));
        if (allowExclude) {
          final buttons = find.byType(SegmentedButton<SelectionType>);
          expect(
            tester.getTopLeft(list).dy,
            moreOrLessEquals(tester.getBottomLeft(buttons).dy),
          );
        }

        // Unmount and let the query cache's garbage-collection timer run out.
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(hours: 1));
      },
    );
  }
}
