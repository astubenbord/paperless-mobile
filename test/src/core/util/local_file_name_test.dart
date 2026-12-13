import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/api/models/document.dart';
import 'package:paperless_mobile/core/store/slices/global_settings.dart';
import 'package:paperless_mobile/core/util/local_file_name.dart';
import 'package:paperless_mobile/features/settings/model/file_name_option.dart';

const _archivedName = '2026-03-01 Stadtwerke Stromrechnung.pdf';

Document _document({
  String? title = 'Stromrechnung',
  String? originalFileName = 'scan_1712345.jpg',
  String? archivedFileName = _archivedName,
}) {
  return Document(
    id: 1,
    title: title,
    originalFileName: originalFileName,
    archivedFileName: archivedFileName,
  );
}

void main() {
  group('localFileName (#730)', () {
    group('Paperless default', () {
      test('uses the archived name for the archived PDF', () {
        expect(localFileName(_document(), original: false), _archivedName);
      });

      test('keeps the extension of the original file (was always .pdf)', () {
        expect(
          localFileName(_document(), original: true),
          '2026-03-01 Stadtwerke Stromrechnung.jpg',
        );
      });

      test('uses the original name without an archived version', () {
        expect(
          localFileName(_document(archivedFileName: null), original: false),
          'scan_1712345.jpg',
        );
      });

      test('falls back to the media file name and flattens paths', () {
        expect(
          localFileName(
            _document(originalFileName: null, archivedFileName: null),
            original: true,
            mediaFilename: '2024/invoice.pdf',
          ),
          '2024 invoice.pdf',
        );
      });
    });

    group('original file name', () {
      test('names the archived PDF after the uploaded file', () {
        expect(
          localFileName(
            _document(),
            original: false,
            option: FileNameOption.originalFileName,
          ),
          'scan_1712345.pdf',
        );
      });

      test('keeps the original extension for the original file', () {
        expect(
          localFileName(
            _document(),
            original: true,
            option: FileNameOption.originalFileName,
          ),
          'scan_1712345.jpg',
        );
      });
    });

    group('document title', () {
      test('names the file after the title', () {
        expect(
          localFileName(
            _document(),
            original: false,
            option: FileNameOption.title,
          ),
          'Stromrechnung.pdf',
        );
      });

      test('uses the served file type without an archived version', () {
        expect(
          localFileName(
            _document(archivedFileName: null),
            original: false,
            option: FileNameOption.title,
          ),
          'Stromrechnung.jpg',
        );
      });

      test('keeps dots that are part of the title', () {
        expect(
          localFileName(
            _document(title: 'Vertrag v1.2'),
            original: false,
            option: FileNameOption.title,
          ),
          'Vertrag v1.2.pdf',
        );
      });

      test('replaces characters that are not allowed in file names', () {
        expect(
          localFileName(
            _document(title: ' Miete 03/2026:  "Wohnung"? '),
            original: false,
            option: FileNameOption.title,
          ),
          'Miete 03-2026- -Wohnung--.pdf',
        );
      });

      test('falls back to the Paperless default for an empty title', () {
        for (final title in [null, '', '   ', '...']) {
          expect(
            localFileName(
              _document(title: title),
              original: false,
              option: FileNameOption.title,
            ),
            _archivedName,
            reason: 'title: "$title"',
          );
        }
      });
    });

    test('returns null if no name can be derived', () {
      expect(
        localFileName(
          _document(
            title: null,
            originalFileName: null,
            archivedFileName: null,
          ),
          original: false,
          option: FileNameOption.title,
        ),
        isNull,
      );
    });
  });

  test('settings stored before #730 default to the Paperless name', () {
    final settings = GlobalSettings.fromJson({'preferred_locale_subtag': 'de'});
    expect(settings.fileNameOption, FileNameOption.paperlessDefault);
  });
}
