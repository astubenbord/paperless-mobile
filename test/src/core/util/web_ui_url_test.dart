import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/core/util/web_ui_url.dart';

void main() {
  group('documentWebUiUri (#579)', () {
    test('appends the document path to the server URL', () {
      expect(
        documentWebUiUri('https://paperless.example.com', 42).toString(),
        'https://paperless.example.com/documents/42',
      );
    });

    test('does not double the slash after a trailing slash', () {
      expect(
        documentWebUiUri('https://paperless.example.com/', 42).toString(),
        'https://paperless.example.com/documents/42',
      );
    });

    test('keeps a path prefix and port', () {
      expect(
        documentWebUiUri('http://192.168.1.10:8000/paperless/', 7).toString(),
        'http://192.168.1.10:8000/paperless/documents/7',
      );
    });

    test('drops a query or fragment of the server URL', () {
      expect(
        documentWebUiUri(
          'https://paperless.example.com/?a=b#top',
          3,
        ).toString(),
        'https://paperless.example.com/documents/3',
      );
    });

    test('ignores surrounding whitespace', () {
      expect(
        documentWebUiUri(' https://paperless.example.com ', 1).toString(),
        'https://paperless.example.com/documents/1',
      );
    });
  });
}
