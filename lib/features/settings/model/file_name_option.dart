import 'package:freezed_annotation/freezed_annotation.dart';

/// How files are named when a document is downloaded, shared or opened in
/// another app.
@JsonEnum()
enum FileNameOption {
  /// The name Paperless-ngx uses for the archived file
  /// (`<created> <correspondent> <title>`), falling back to the original
  /// file name for documents without an archived version.
  paperlessDefault,

  /// The name of the file as it was originally uploaded.
  originalFileName,

  /// The document's title.
  title,
}
