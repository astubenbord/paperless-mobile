import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/core/store/slices/global_settings.dart';

void main() {
  group('GlobalSettings.showFileNameOnUpload (#696)', () {
    test('shows the file name field by default', () {
      expect(
        const GlobalSettings(preferredLocaleSubtag: 'en').showFileNameOnUpload,
        isTrue,
      );
    });

    test('is stored and restored', () {
      final json = const GlobalSettings(
        preferredLocaleSubtag: 'en',
        showFileNameOnUpload: false,
      ).toJson();
      expect(GlobalSettings.fromJson(json).showFileNameOnUpload, isFalse);
    });

    test('settings stored before #696 keep showing the field', () {
      final json = const GlobalSettings(preferredLocaleSubtag: 'en').toJson()
        ..remove('show_file_name_on_upload');
      expect(GlobalSettings.fromJson(json).showFileNameOnUpload, isTrue);
    });
  });
}
