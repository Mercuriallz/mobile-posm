import 'package:floxy_flutter/floxy_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/config/app_config.dart';

/// Titik masuk bersama semua flavor.
void bootstrap(Flavor flavor) {
  // Floxy (alat uji agent) hanya di debug. Aplikasi memakai widget bawaan Material
  // (InkWell/FilledButton/TextField) sehingga FloxyConfiguration bawaan sudah cukup;
  // bila nanti ada widget tombol kustom, isi isInteractiveElement/extractText di sini.
  if (kDebugMode) {
    FloxyBinding.ensureInitialized();
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig.forFlavor(flavor)),
      ],
      child: const KasirApp(),
    ),
  );
}
