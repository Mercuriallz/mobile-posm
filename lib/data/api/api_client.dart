import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import 'auth_interceptor.dart';
import 'token_storage.dart';

/// Membangun Dio untuk backend. Dipisah supaya test bisa menyuntik adapter palsu.
class ApiClient {
  ApiClient._(this.dio, this.refresher);

  final Dio dio;
  final TokenRefresher refresher;

  factory ApiClient.create({
    required AppConfig config,
    required TokenStorage storage,
    void Function()? onSessionExpired,
    HttpClientAdapter? adapter,
  }) {
    BaseOptions opts() => BaseOptions(
      baseUrl: config.apiBase,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    );
    final refreshDio = Dio(opts());
    final dio = Dio(opts());
    if (adapter != null) {
      refreshDio.httpClientAdapter = adapter;
      dio.httpClientAdapter = adapter;
    }
    final refresher = TokenRefresher(
      storage: storage,
      refreshDio: refreshDio,
      onSessionExpired: onSessionExpired,
    );
    dio.interceptors.add(
      AuthInterceptor(storage: storage, refresher: refresher, dio: dio),
    );
    return ApiClient._(dio, refresher);
  }
}
