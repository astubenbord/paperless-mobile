/// Builds the URL of a document's page in the Paperless-ngx web UI, which
/// serves document details at `<server>/documents/<id>`.
///
/// [serverUrl] may contain a path, e.g. when Paperless-ngx runs under
/// `https://example.com/paperless/`; the document path is appended to it.
Uri documentWebUiUri(String serverUrl, int documentId) {
  final server = Uri.parse(serverUrl.trim());
  final segments = [
    ...server.pathSegments.where((segment) => segment.isNotEmpty),
    'documents',
    '$documentId',
  ];
  return Uri(
    scheme: server.scheme,
    userInfo: server.userInfo,
    host: server.host,
    port: server.hasPort ? server.port : null,
    pathSegments: segments,
  );
}
