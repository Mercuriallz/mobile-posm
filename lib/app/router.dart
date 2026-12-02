import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/activation/login_screen.dart';
import '../features/activation/outlet_picker_screen.dart';
import '../features/auth_pin/pin_screen.dart';
import '../features/pos/pos_screen.dart';
import '../features/settings/rejected_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shift/shift_views.dart';
import 'providers.dart';

abstract final class Routes {
  static const splash = '/';
  static const login = '/login';
  static const outlet = '/outlet';
  static const pin = '/pin';
  static const pos = '/pos';
  static const settings = '/settings';
  static const closeShift = '/shift/close';
  static const rejected = '/rejected';
}

/// Jembatan Riverpod -> go_router agar redirect dievaluasi ulang saat sesi berubah.
class _SessionListenable extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = _SessionListenable();
  ref.listen(sessionProvider, (_, _) => listenable.ping());
  ref.onDispose(listenable.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: listenable,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final loc = state.matchedLocation;
      final s = session.value;
      if (s == null) return loc == Routes.splash ? null : Routes.splash;
      if (!s.loggedIn) {
        // Perangkat aktif: kasir masuk PIN (pemilik/manajer boleh lewat /login). Belum aktif: login pemilik.
        if (s.activated) {
          return (loc == Routes.pin || loc == Routes.login) ? null : Routes.pin;
        }
        return loc == Routes.login ? null : Routes.login;
      }
      if (!s.activated) return loc == Routes.outlet ? null : Routes.outlet;
      if (loc == Routes.splash ||
          loc == Routes.login ||
          loc == Routes.outlet ||
          loc == Routes.pin) {
        return Routes.pos;
      }
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const _Splash()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: Routes.outlet,
        builder: (_, _) => const OutletPickerScreen(),
      ),
      GoRoute(path: Routes.pin, builder: (_, _) => const PinScreen()),
      GoRoute(path: Routes.pos, builder: (_, _) => const PosScreen()),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: Routes.closeShift,
        builder: (_, _) => const CloseShiftScreen(),
      ),
      GoRoute(path: Routes.rejected, builder: (_, _) => const RejectedScreen()),
    ],
  );
});

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
