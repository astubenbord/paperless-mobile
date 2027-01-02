import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/repository/document_repository.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _FakeHttpClientAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Consume the body like a real adapter would.
    await requestStream?.drain<void>();
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

Dio _client(Future<ResponseBody> Function(RequestOptions options) onFetch) {
  return Dio(
    BaseOptions(
      baseUrl: 'https://paperless.example.com',
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 10),
    ),
  )..httpClientAdapter = _FakeHttpClientAdapter(onFetch);
}

ResponseBody _taskIdResponse() {
  return ResponseBody.fromString(
    jsonEncode('0b8f8d36-0000-4000-8000-000000000000'),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Never _receiveTimeout(RequestOptions options) {
  throw DioException.receiveTimeout(
    timeout: options.receiveTimeout!,
    requestOptions: options,
  );
}

final _bytes = Uint8List.fromList(List.filled(1024, 0));

void main() {
  group('PaperlessDocumentsApiImpl.create', () {
    test('uses the upload timeout for sending and receiving', () async {
      RequestOptions? captured;
      final api = PaperlessDocumentsApiImpl(
        _client((options) async {
          captured = options;
          return _taskIdResponse();
        }),
      );

      await api.create(_bytes, filename: 'scan.jpg');

      expect(captured!.path, '/api/documents/post_document/');
      expect(captured!.sendTimeout, PaperlessDocumentsApiImpl.uploadTimeout);
      expect(captured!.receiveTimeout, PaperlessDocumentsApiImpl.uploadTimeout);
      expect(
        PaperlessDocumentsApiImpl.uploadTimeout,
        greaterThan(const Duration(seconds: 60)),
      );
    });

    test('keeps the default receive timeout for other requests', () async {
      RequestOptions? captured;
      final client = _client((options) async {
        captured = options;
        return _taskIdResponse();
      });

      await client.get<String>('/api/documents/1/');

      expect(captured!.receiveTimeout, const Duration(seconds: 15));
    });

    test('reports a receive timeout as requestTimedOut', () async {
      final api = PaperlessDocumentsApiImpl(_client(_receiveTimeout));

      await expectLater(
        api.create(_bytes, filename: 'scan.jpg'),
        throwsA(
          isA<PaperlessApiException>().having(
            (e) => e.code,
            'code',
            ErrorCode.requestTimedOut,
          ),
        ),
      );
    });
  });

  group('DocumentRepository.createDocumentMutation', () {
    test('reports a failed upload as MutationError instead of throwing, '
        'so the caller has to check the result', () async {
      final repository = DocumentRepository(
        PaperlessDocumentsApiImpl(_client(_receiveTimeout)),
      );

      final state = await repository
          .createDocumentMutation(_bytes, filename: 'scan.jpg')
          .mutate();

      expect(state, isA<MutationError>());
      expect(state.data, isNull);
      expect(
        (state as MutationError).error,
        isA<PaperlessApiException>().having(
          (e) => e.code,
          'code',
          ErrorCode.requestTimedOut,
        ),
      );
    });
  });
}
