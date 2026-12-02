import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/core/errors/app_exception.dart';
import 'package:mobile_pos/data/api/api_client.dart';
import 'package:mobile_pos/data/api/token_storage.dart';

/// Server palsi: /auth/refresh merotasi token sekali pakai; pemakaian ulang token lama = error.
class FakeServer implements HttpClientAdapter {
  int refreshCalls = 0;
  int currentGen = 1; // access token yang sah: "a$currentGen"
  bool refuseRefresh = false;
  bool networkDownOnRefresh = false;
  final usedRefresh = <String>{};
  final List<String> log = [];

  @override
  void close({bool force = false}) {}

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    log.add('${o.method} ${o.path}');
    if (o.path == '/auth/refresh') {
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      if (networkDownOnRefresh) {
        throw DioException.connectionError(requestOptions: o, reason: 'down');
      }
      final rt = (o.data as Map<String, dynamic>)['refreshToken'] as String;
      if (refuseRefresh || usedRefresh.contains(rt)) {
        return _json(401, {
          'code': 'INVALID_REFRESH_TOKEN',
          'message': 'Sesi habis',
        });
      }
      usedRefresh.add(rt);
      currentGen++;
      return _json(200, {
        'accessToken': 'a$currentGen',
        'refreshToken': 'r$currentGen',
        'expiresIn': 900,
      });
    }
    final auth = o.headers['Authorization'];
    if (auth == 'Bearer a$currentGen') {
      return _json(200, {'ok': true, 'path': o.path});
    }
    return _json(401, {'code': 'UNAUTHORIZED', 'message': 'Token kedaluwarsa'});
  }
}

void main() {
  late FakeServer server;
  late MemoryTokenStorage storage;
  late ApiClient client;
  var expired = 0;

  setUp(() async {
    server = FakeServer();
    storage = MemoryTokenStorage();
    expired = 0;
    await storage.write(
      const TokenPair(accessToken: 'a0', refreshToken: 'r1'),
    ); // access sudah usang
    client = ApiClient.create(
      config: const AppConfig(flavor: Flavor.dev, baseUrl: 'http://x'),
      storage: storage,
      adapter: server,
      onSessionExpired: () => expired++,
    );
  });

  test('401 -> refresh sekali -> request diulang dengan token baru', () async {
    final res = await client.dio.get<Map<String, dynamic>>('/products');
    expect(res.data!['ok'], isTrue);
    expect(server.refreshCalls, 1);
    expect((await storage.read())!.refreshToken, 'r2');
  });

  test('banyak request 401 bersamaan -> HANYA satu /auth/refresh', () async {
    final results = await Future.wait([
      for (var i = 0; i < 8; i++) client.dio.get<Map<String, dynamic>>('/p$i'),
    ]);
    expect(results.every((r) => r.data!['ok'] == true), isTrue);
    expect(server.refreshCalls, 1, reason: 'refresh harus diserialisasi');
    expect(expired, 0);
  });

  test('request yang gagal setelah token sudah dirotasi request lain tidak merefresh lagi', () async {
    await client.dio.get<dynamic>('/a'); // merotasi ke a2/r2
    // Request lambat membawa token lama a0 padahal tersimpan a2: harus langsung ulang tanpa refresh.
    final res = await client.dio.get<Map<String, dynamic>>(
      '/b',
      options: Options(headers: {'Authorization': 'Bearer a0'}),
    );
    expect(res.data!['ok'], isTrue);
    expect(server.refreshCalls, 1);
  });

  test('refresh ditolak -> token dihapus & sesi dinyatakan berakhir', () async {
    server.refuseRefresh = true;
    await expectLater(
      client.dio.get<dynamic>('/products'),
      throwsA(isA<DioException>()),
    );
    expect(await storage.read(), isNull);
    expect(expired, 1);
  });

  test(
    'jaringan putus saat refresh -> token DIPERTAHANKAN (kasir tetap offline)',
    () async {
      server.networkDownOnRefresh = true;
      await expectLater(
        client.dio.get<dynamic>('/products'),
        throwsA(isA<DioException>()),
      );
      expect(await storage.read(), isNotNull);
      expect(expired, 0);
    },
  );

  test(
    'request publik (login) tidak ditempeli token dan tidak di-refresh',
    () async {
      await expectLater(
        client.dio.get<dynamic>(
          '/public',
          options: Options(extra: {'no_auth': true}),
        ),
        throwsA(isA<DioException>()),
      );
      expect(server.refreshCalls, 0);
    },
  );

  test('AppException memetakan {code,message} dan kode lokal', () {
    final e = AppException.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 403,
          data: {
            'code': 'ROLE_NOT_ALLOWED',
            'message': 'Akun kasir masuk lewat aplikasi kasir',
          },
        ),
      ),
    );
    expect(e.code, 'ROLE_NOT_ALLOWED');
    expect(e.userMessage, 'Akun kasir masuk lewat aplikasi kasir.');
    final n = AppException.fromDio(
      DioException.connectionError(
        requestOptions: RequestOptions(path: '/x'),
        reason: 'x',
      ),
    );
    expect(n.isNetwork, isTrue);
  });
}
