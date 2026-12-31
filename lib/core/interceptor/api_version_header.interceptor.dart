import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:paperless_mobile/constants.dart';

class ApiVersionHeaderInterceptor extends Interceptor {
  final int? Function() getApiVersion;
  ApiVersionHeaderInterceptor(this.getApiVersion);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final apiVersion = getApiVersion();
    if (apiVersion != null) {
      final effectiveApiVersion = min(apiVersion, latestSupportedApiVersion);

      options.headers.addEntries([
        MapEntry(
          HttpHeaders.acceptHeader,
          'application/json; version=$effectiveApiVersion',
        ),
      ]);
    } else {
      options.headers.addEntries([
        MapEntry(HttpHeaders.acceptHeader, 'application/json'),
      ]);
    }

    handler.next(options);
  }
}
