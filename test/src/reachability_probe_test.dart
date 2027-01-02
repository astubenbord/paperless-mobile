import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:paperless_mobile/constants.dart';
import 'package:paperless_mobile/core/security/session_manager_impl.dart';
import 'package:paperless_mobile/core/service/connectivity_status_service.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';
import 'package:paperless_mobile/features/login/model/reachability_status.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  )
  onFetch;

  _FakeHttpClientAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return onFetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeConnectivity implements Connectivity {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.wifi,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      Stream.value([ConnectivityResult.wifi]);
}

void main() {
  setUpAll(() {
    logger = Logger(level: Level.off);
  });

  group('Lightweight reachability & API version probes (#704)', () {
    test(
      'isPaperlessServerReachable treats 302 from HEAD /api/ as reachable without following the redirect or requesting /api/schema/',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));

        final requestedPaths = <String>[];
        server.listen((HttpRequest request) async {
          requestedPaths.add('${request.method} ${request.uri.path}');
          if (request.uri.path == '/api/') {
            request.response.statusCode = HttpStatus.found;
            request.response.headers.set(
              HttpHeaders.locationHeader,
              'schema/view/',
            );
            await request.response.close();
          } else if (request.uri.path == '/api/schema/view/') {
            request.response.statusCode = HttpStatus.ok;
            await request.response.close();
          } else {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
          }
        });

        final service = ConnectivityStatusServiceImpl(_FakeConnectivity());
        final status = await service.isPaperlessServerReachable(
          'http://${server.address.address}:${server.port}',
        );

        expect(status, ReachabilityStatus.reachable);
        expect(requestedPaths, ['HEAD /api/']);
        expect(
          requestedPaths.map((r) => r.split(' ').last),
          isNot(contains('/api/schema/')),
        );
      },
    );

    test(
      'getApiVersion requests HEAD /api/profile/ instead of /api/schema/ and parses x-api-version',
      () async {
        final sessionManager = SessionManagerImpl();
        addTearDown(sessionManager.resetSettings);

        RequestOptions? capturedOptions;
        sessionManager.client.httpClientAdapter = _FakeHttpClientAdapter((
          options,
          _,
          _,
        ) async {
          capturedOptions = options;
          return ResponseBody.fromString(
            '',
            HttpStatus.ok,
            headers: {
              'x-api-version': ['9'],
            },
          );
        });

        final version = await sessionManager.getApiVersion();

        expect(version, 9);
        expect(capturedOptions, isNotNull);
        expect(capturedOptions!.method, 'HEAD');
        expect(capturedOptions!.path, '/api/profile/');
      },
    );

    test('getApiVersion fails when the version header is missing', () async {
      final sessionManager = SessionManagerImpl();
      addTearDown(sessionManager.resetSettings);

      sessionManager.client.httpClientAdapter = _FakeHttpClientAdapter((
        options,
        _,
        _,
      ) async {
        return ResponseBody.fromString('', HttpStatus.ok);
      });

      await expectLater(sessionManager.getApiVersion(), throwsFormatException);
    });

    test('uses the detected version for subsequent requests', () async {
      for (final version in [8, 9, 10, 11]) {
        final manager = SessionManagerImpl();
        final requests = <RequestOptions>[];
        manager.client.httpClientAdapter = _FakeHttpClientAdapter((
          options,
          _,
          _,
        ) async {
          requests.add(options);
          return ResponseBody.fromString(
            '',
            HttpStatus.ok,
            headers: {
              'x-api-version': ['$version'],
            },
          );
        });

        expect(await manager.getApiVersion(), version);
        expect(await manager.getApiVersion(), version);
        await manager.client.get('/api/documents/');

        expect(requests, hasLength(2));
        expect(
          requests.first.headers[HttpHeaders.acceptHeader],
          'application/json',
        );
        final requestedVersion = version > latestSupportedApiVersion
            ? latestSupportedApiVersion
            : version;
        expect(
          requests.last.headers[HttpHeaders.acceptHeader],
          'application/json; version=$requestedVersion',
        );
        manager.resetSettings();
      }
    });

    test(
      'temporary sessions cannot change the active session version',
      () async {
        final active = SessionManagerImpl();
        final temporary = SessionManagerImpl();
        addTearDown(active.resetSettings);
        addTearDown(temporary.resetSettings);

        RequestOptions? activeRequest;
        active.client.httpClientAdapter = _FakeHttpClientAdapter((
          options,
          _,
          _,
        ) async {
          activeRequest = options;
          return ResponseBody.fromString(
            '',
            HttpStatus.ok,
            headers: {
              'x-api-version': ['9'],
            },
          );
        });

        expect(await active.getApiVersion(), 9);
        temporary.updateSettings(baseUrl: 'https://other.example.com');
        temporary.resetSettings();
        await active.client.get('/api/documents/');
        expect(
          activeRequest!.headers[HttpHeaders.acceptHeader],
          'application/json; version=9',
        );
        expect(await active.getApiVersion(), 9);
      },
    );

    test('reprobes the version after session settings change', () async {
      final manager = SessionManagerImpl();
      addTearDown(manager.resetSettings);
      var serverVersion = 9;
      final requests = <RequestOptions>[];
      manager.client.httpClientAdapter = _FakeHttpClientAdapter((
        options,
        _,
        _,
      ) async {
        requests.add(options);
        return ResponseBody.fromString(
          '',
          HttpStatus.ok,
          headers: {
            'x-api-version': ['$serverVersion'],
          },
        );
      });

      expect(await manager.getApiVersion(), 9);
      manager.updateSettings(baseUrl: 'https://other.example.com');
      serverVersion = 10;
      expect(await manager.getApiVersion(), 10);
      await manager.client.get('/api/documents/');
      expect(requests[1].headers[HttpHeaders.acceptHeader], 'application/json');
      expect(
        requests[2].headers[HttpHeaders.acceptHeader],
        'application/json; version=10',
      );
    });

    test('does not install a version from a previous session', () async {
      final manager = SessionManagerImpl();
      addTearDown(manager.resetSettings);
      final response = Completer<ResponseBody>();
      manager.client.httpClientAdapter = _FakeHttpClientAdapter(
        (_, _, _) => response.future,
      );

      final version = manager.getApiVersion();
      await Future<void>.delayed(Duration.zero);
      manager.updateSettings(baseUrl: 'https://other.example.com');
      response.complete(
        ResponseBody.fromString(
          '',
          HttpStatus.ok,
          headers: {
            'x-api-version': ['9'],
          },
        ),
      );
      await expectLater(version, throwsStateError);
    });
  });
}
