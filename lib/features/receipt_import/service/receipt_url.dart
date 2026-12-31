import 'package:paperless_mobile/core/global/constants.dart';
import 'package:path/path.dart' as p;

/// Extracts the web address from the content of a scanned QR code.
///
/// Returns `null` if the code does not contain a link. This is the case for
/// the QR codes printed on German paper receipts, for example, which only hold
/// the signature data of the cash register.
Uri? parseReceiptUrl(String content) {
  final url = Uri.tryParse(content.trim());
  if (url == null || url.host.isEmpty) return null;
  if (!url.isScheme('https') && !url.isScheme('http')) return null;
  return url;
}

/// Whether the path of [url] looks like a file paperless can consume.
bool hasDocumentExtension(Uri url) {
  final extension = p.url.extension(url.path).toLowerCase();
  return supportedFileExtensions.contains(extension);
}
