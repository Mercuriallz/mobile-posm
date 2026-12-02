import 'dart:io' show Platform;

/// Lingkungan aplikasi. Dipilih lewat entrypoint (main_dev/main_staging/main_prod).
enum Flavor { dev, staging, prod }

class AppConfig {
  const AppConfig({required this.flavor, required this.baseUrl});

  final Flavor flavor;

  /// URL backend tanpa garis miring di belakang. Prefix `/api/v1` ditambahkan oleh klien.
  final String baseUrl;

  String get apiBase => '$baseUrl/api/v1';

  String get name => switch (flavor) {
    Flavor.dev => 'DEV',
    Flavor.staging => 'STAGING',
    Flavor.prod => 'PROD',
  };

  bool get isProd => flavor == Flavor.prod;

  /// URL bisa ditimpa saat build: `--dart-define=API_BASE_URL=http://192.168.1.5:3000`.
  static const _override = String.fromEnvironment('API_BASE_URL');

  factory AppConfig.forFlavor(Flavor flavor) {
    final url = switch (flavor) {
      // Emulator Android memakai 10.0.2.2 untuk menjangkau localhost Mac/PC.
      Flavor.dev =>
        Platform.isAndroid ? 'http://10.0.2.2:3000' : 'http://localhost:3000',
      Flavor.staging => 'https://api-staging.pos.example.com', // TODO: isi URL staging sungguhan.
      Flavor.prod =>
        'https://api.pos.example.com', // TODO: isi URL produksi sungguhan.
    };
    return AppConfig(
      flavor: flavor,
      baseUrl: _override.isNotEmpty ? _override : url,
    );
  }
}
