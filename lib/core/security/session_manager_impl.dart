import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/interceptor/api_version_header.interceptor.dart';
import 'package:paperless_mobile/core/interceptor/dio_offline_interceptor.dart';
import 'package:paperless_mobile/core/interceptor/dio_unauthorized_interceptor.dart';
import 'package:paperless_mobile/core/interceptor/persistent_logging_interceptor.dart';
import 'package:paperless_mobile/core/interceptor/retry_on_connection_change_interceptor.dart';
import 'package:paperless_mobile/core/security/session_manager.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';
import 'package:paperless_mobile/features/login/model/client_certificate.dart';
import 'package:paperless_mobile/features/login/server_connection/model/header_entry.dart';

/// Manages the security context, authentication and base request URL for
/// an underlying [Dio] client which is injected into all services
/// requiring authenticated access to the Paperless REST API.
class SessionManagerImpl extends ValueNotifier<Dio> implements SessionManager {
  int? _apiVersion;
  int _sessionRevision = 0;
  @override
  Dio get client => value;

  SessionManagerImpl([List<Interceptor> interceptors = const []])
    : super(_initDio()) {
    client.interceptors.addAll([
      ...interceptors,
      ApiVersionHeaderInterceptor(() => _apiVersion),
      DioUnauthorizedInterceptor(),
      DioHttpErrorInterceptor(),
      DioOfflineInterceptor(),
      RetryOnConnectionChangeInterceptor(dio: client),
      PersistentLoggingInterceptor(),
    ]);
  }

  static Dio _initDio() {
    //en- and decoded by utf8 by default
    final Dio dio = Dio(
      BaseOptions(
        contentType: Headers.jsonContentType,
        followRedirects: true,
        maxRedirects: 10,
      ),
    );
    dio.options
      ..connectTimeout = const Duration(seconds: 5)
      ..receiveTimeout = const Duration(seconds: 15)
      ..sendTimeout = const Duration(seconds: 10)
      ..responseType = ResponseType.json;
    (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () =>
        HttpClient()
          ..idleTimeout = 15.seconds
          ..badCertificateCallback = (cert, host, port) => true;

    return dio;
  }

  @override
  void updateSettings({
    String? baseUrl,
    String? authToken,
    ClientCertificate? clientCertificate,
    List<HeaderEntry>? additionalHeaders,
    bool broadcast = true,
  }) {
    if (clientCertificate != null) {
      final context = SecurityContext()
        ..usePrivateKeyBytes(
          clientCertificate.bytes,
          password: clientCertificate.passphrase,
        )
        ..useCertificateChainBytes(
          clientCertificate.bytes,
          password: clientCertificate.passphrase,
        )
        ..setTrustedCertificatesBytes(
          clientCertificate.bytes,
          password: clientCertificate.passphrase,
        );
      final adapter = IOHttpClientAdapter()
        ..createHttpClient = () => HttpClient(context: context)
          ..badCertificateCallback =
              (X509Certificate cert, String host, int port) => true;

      client.httpClientAdapter = adapter;
    }

    if (baseUrl != null) {
      client.options.baseUrl = baseUrl;
    }

    if (additionalHeaders != null && additionalHeaders.isNotEmpty) {
      client.options.headers.addEntries(
        additionalHeaders
            .where((header) => header.enabled)
            .map((header) => MapEntry(header.key.trim(), header.value.trim())),
      );
    }

    if (authToken != null) {
      client.options.headers.addEntries([
        MapEntry(HttpHeaders.authorizationHeader, 'Token $authToken'),
      ]);
    }

    _sessionRevision++;
    _apiVersion = null;

    if (broadcast) {
      notifyListeners();
    }
  }

  @override
  Future<int> getApiVersion() async {
    if (_apiVersion != null) {
      return _apiVersion!;
    }
    final sessionRevision = _sessionRevision;
    try {
      final response = await client.head(
        "/api/profile/",
        options: Options(receiveTimeout: 5.seconds, sendTimeout: 5.seconds),
      );
      final apiVersionHeader = response.headers.value('x-api-version');
      final apiVersion = int.tryParse(apiVersionHeader ?? '');
      if (apiVersion == null || apiVersion <= 0) {
        throw FormatException('Invalid or missing X-Api-Version header');
      }
      if (sessionRevision != _sessionRevision) {
        throw StateError('Session changed while retrieving the API version');
      }
      _apiVersion = apiVersion;
      return apiVersion;
    } catch (e, stackTrace) {
      logger.fe(
        'Failed to retrieve API version from server.',
        error: e,
        stackTrace: stackTrace,
        className: runtimeType.toString(),
        methodName: 'getApiVersion',
      );
      rethrow;
    }
  }

  @override
  void resetSettings({bool broadcast = true}) {
    client.httpClientAdapter = IOHttpClientAdapter();
    client.options.baseUrl = '';
    client.options.headers.clear();
    _sessionRevision++;
    _apiVersion = null;
    if (broadcast) {
      notifyListeners();
    }
  }
}
