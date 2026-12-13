import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/constants.dart';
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
  /// API version negotiated with the server, clamped to the range this app
  /// supports. Kept per instance so that short-lived managers (e.g. for
  /// reachability checks) cannot reset the version of the main session.
  int? _apiVersion;
  @override
  Dio get client => value;

  SessionManagerImpl([List<Interceptor> interceptors = const []])
    : super(_initDio(interceptors)) {
    value.interceptors.insert(
      interceptors.length,
      ApiVersionHeaderInterceptor(() => _apiVersion),
    );
  }

  static int _clampApiVersion(int apiVersion) =>
      apiVersion.clamp(minSupportedApiVersion, latestSupportedApiVersion);

  static Dio _initDio(List<Interceptor> interceptors) {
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

    dio.interceptors.addAll([
      ...interceptors,
      DioUnauthorizedInterceptor(),
      DioHttpErrorInterceptor(),
      DioOfflineInterceptor(),
      RetryOnConnectionChangeInterceptor(dio: dio),
      PersistentLoggingInterceptor(),
    ]);
    return dio;
  }

  @override
  void updateSettings({
    String? baseUrl,
    String? authToken,
    int? apiVersion,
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
      if (baseUrl != client.options.baseUrl) {
        // A different server may speak a different API version.
        _apiVersion = null;
      }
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

    if (apiVersion != null) {
      _apiVersion = _clampApiVersion(apiVersion);
    }

    if (broadcast) {
      notifyListeners();
    }
  }

  @override
  Future<int> getApiVersion() async {
    if (_apiVersion != null) {
      return _apiVersion!;
    }
    try {
      final response = await client.head(
        "/api/profile/",
        options: Options(receiveTimeout: 5.seconds, sendTimeout: 5.seconds),
      );
      final apiVersionHeader = response.headers.value('x-api-version');
      if (apiVersionHeader != null) {
        // Cache the version so that all following requests ask the server for
        // the API version this app was built against. Without it, newer
        // servers answer in their latest format (e.g. v10 drops
        // show_on_dashboard/show_in_sidebar from saved views).
        _apiVersion = _clampApiVersion(int.parse(apiVersionHeader));
        return int.parse(apiVersionHeader);
      } else {
        logger.fw(
          'API version header not found in response. Defaulting to minimum supported version.',
          className: runtimeType.toString(),
          methodName: 'getApiVersion',
        );
        return minSupportedApiVersion;
      }
    } catch (e, stackTrace) {
      logger.fe(
        'Failed to retrieve API version from server. Defaulting to minimum supported version.',
        error: e,
        stackTrace: stackTrace,
        className: runtimeType.toString(),
        methodName: 'getApiVersion',
      );
      return minSupportedApiVersion;
    }
  }

  @override
  void resetSettings({bool broadcast = true}) {
    client.httpClientAdapter = IOHttpClientAdapter();
    client.options.baseUrl = '';
    client.options.headers.clear();
    _apiVersion = null;
    if (broadcast) {
      notifyListeners();
    }
  }
}
