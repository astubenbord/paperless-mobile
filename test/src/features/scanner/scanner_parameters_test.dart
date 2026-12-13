import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/features/scanner/models/scan_result.dart';
import 'package:paperless_mobile/features/scanner/models/scanner_parameters.dart';

void main() {
  group('ScannerParameters.defaultColorFilter (#503)', () {
    test('defaults to no filter', () {
      expect(
        const ScannerParameters().defaultColorFilter,
        ScanColorFilter.none,
      );
    });

    test('is stored and restored', () {
      for (final filter in ScanColorFilter.values) {
        final json = const ScannerParameters()
            .copyWith(defaultColorFilter: filter)
            .toJson();
        expect(ScannerParameters.fromJson(json).defaultColorFilter, filter);
      }
    });

    test('parameters stored before #503 default to no filter', () {
      final json = const ScannerParameters().toJson()
        ..remove('defaultColorFilter')
        ..remove('default_color_filter');
      expect(
        ScannerParameters.fromJson(json).defaultColorFilter,
        ScanColorFilter.none,
      );
    });
  });
}
