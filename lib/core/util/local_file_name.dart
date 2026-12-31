import 'package:paperless_mobile/api/models/document.dart';
import 'package:paperless_mobile/features/settings/model/file_name_option.dart';
import 'package:path/path.dart' as p;

/// Characters that are not allowed in file names on Android, iOS or the
/// file systems documents are commonly copied to.
final _forbiddenCharacters = RegExp(r'[\\/:*?"<>|\x00-\x1F]');

/// Builds the name, including the extension, of the local file [document] is
/// saved to.
///
/// [original] tells whether the original file is requested rather than the
/// archived PDF. Paperless-ngx serves the original file if a document has no
/// archived version, so the extension follows the file that is actually
/// served. [mediaFilename] is the stored file name from the document's
/// metadata, used if the document has no original file name.
///
/// Returns `null` if no usable name can be derived.
String? localFileName(
  Document document, {
  required bool original,
  FileNameOption option = FileNameOption.paperlessDefault,
  String? mediaFilename,
}) {
  final originalName = document.originalFileName ?? mediaFilename;
  final defaultName = document.archivedFileName ?? originalName;

  final servesOriginal = original || document.archivedFileName == null;
  final extension = servesOriginal
      ? p.extension(_flatten(originalName ?? ''))
      : '.pdf';

  final base = switch (option) {
    FileNameOption.paperlessDefault => _stem(defaultName),
    FileNameOption.originalFileName => _stem(originalName),
    FileNameOption.title => _sanitize(document.title),
  };
  final name = (base?.isNotEmpty ?? false) ? base : _stem(defaultName);
  if (name == null || name.isEmpty) {
    return null;
  }
  return '$name$extension';
}

/// Treats path separators in [name] as part of the name rather than as
/// directories, e.g. for a storage path like `2024/invoice.pdf`.
String _flatten(String name) => name.replaceAll('/', ' ');

String? _stem(String? fileName) {
  if (fileName == null) {
    return null;
  }
  return _sanitize(p.basenameWithoutExtension(_flatten(fileName)));
}

String? _sanitize(String? name) {
  if (name == null) {
    return null;
  }
  return name
      .replaceAll(_forbiddenCharacters, '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      // Trailing dots are dropped by some file systems and would merge with
      // the extension.
      .replaceAll(RegExp(r'[. ]+$'), '');
}
