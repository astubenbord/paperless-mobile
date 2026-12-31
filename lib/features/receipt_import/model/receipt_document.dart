import 'dart:convert';
import 'dart:typed_data';

/// A digital receipt which is ready to be uploaded to paperless.
class ReceiptDocument {
  final Uint8List bytes;

  /// File extension including the leading dot, e.g. `.pdf`.
  final String extension;

  const ReceiptDocument({required this.bytes, required this.extension});

  /// Creates a document from [bytes] or returns `null` if they are not of a
  /// type paperless can consume.
  ///
  /// The type is derived from the content only, since web servers frequently
  /// send wrong content types (or an HTML error page instead of a document).
  static ReceiptDocument? fromBytes(Uint8List bytes) {
    final extension = detectDocumentExtension(bytes);
    if (extension == null) return null;
    return ReceiptDocument(bytes: bytes, extension: extension);
  }
}

/// Detects the file extension of a document based on its signature.
String? detectDocumentExtension(Uint8List bytes) {
  bool startsWith(List<int> signature) {
    if (bytes.length < signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }

  if (startsWith(const [0x89, 0x50, 0x4E, 0x47])) return '.png';
  if (startsWith(const [0xFF, 0xD8, 0xFF])) return '.jpg';
  if (startsWith(ascii.encode('GIF8'))) return '.gif';
  if (startsWith(const [0x49, 0x49, 0x2A, 0x00]) ||
      startsWith(const [0x4D, 0x4D, 0x00, 0x2A])) {
    return '.tiff';
  }

  // Some generators prepend a byte order mark or whitespace to the PDF header.
  final headLength = bytes.length < 64 ? bytes.length : 64;
  final head = latin1.decode(Uint8List.sublistView(bytes, 0, headLength));
  if (RegExp(r'^(\u00EF\u00BB\u00BF)?\s*%PDF-').hasMatch(head)) return '.pdf';

  return null;
}
