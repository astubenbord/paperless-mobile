import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:paperless_mobile/features/receipt_import/model/receipt_document.dart';

/// Downloads digital receipts from the website of a retailer.
///
/// Uses its own [Dio] instance on purpose: The one of the session manager adds
/// the credentials of the paperless server to every request, which must never
/// be sent to a third party.
class ReceiptDownloader {
  static const maxSizeInBytes = 30 * 1024 * 1024;

  final Dio _dio;

  ReceiptDownloader([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );

  /// Returns `null` if there is no usable document at the given [url].
  Future<ReceiptDocument?> download(
    Uri url, {
    String? userAgent,
    String? cookies,
  }) async {
    final cancelToken = CancelToken();
    try {
      final response = await _dio.getUri<List<int>>(
        url,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {
            HttpHeaders.userAgentHeader: ?userAgent,
            if (cookies != null && cookies.isNotEmpty)
              HttpHeaders.cookieHeader: cookies,
          },
        ),
        onReceiveProgress: (received, _) {
          if (received > maxSizeInBytes && !cancelToken.isCancelled) {
            cancelToken.cancel();
          }
        },
      );
      final data = response.data;
      if (data == null) return null;
      return ReceiptDocument.fromBytes(Uint8List.fromList(data));
    } on DioException {
      return null;
    }
  }

  void close() => _dio.close(force: true);
}
