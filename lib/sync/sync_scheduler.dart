import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';

/// Menjalankan sinkron di latar belakang selama perangkat aktif & kasir masuk:
/// saat aplikasi dibuka/sesi siap, tiap [pushEvery] (kirim outbox), tiap [pullEvery] (tarik master data),
/// dan saat koneksi kembali. Gangguan jaringan tidak pernah memblokir kasir.
class SyncScheduler extends ConsumerStatefulWidget {
  const SyncScheduler({
    super.key,
    required this.child,
    this.pushEvery = const Duration(seconds: 30),
    this.pullEvery = const Duration(minutes: 5),
  });
  final Widget child;
  final Duration pushEvery;
  final Duration pullEvery;

  @override
  ConsumerState<SyncScheduler> createState() => _SyncSchedulerState();
}

class _SyncSchedulerState extends ConsumerState<SyncScheduler>
    with WidgetsBindingObserver {
  Timer? _push;
  Timer? _pull;
  StreamSubscription<bool>? _conn;
  bool? _wasOnline;
  bool _started = false;

  bool get _ready => ref.read(sessionProvider).value?.ready ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final push = ref.read(pushControllerProvider.notifier)..attach();
    _push = Timer.periodic(widget.pushEvery, (_) {
      if (_ready) unawaited(push.flush());
    });
    _pull = Timer.periodic(widget.pullEvery, (_) {
      if (_ready) unawaited(ref.read(syncControllerProvider.notifier).run());
    });
    _conn = ref
        .read(connectivityStreamProvider)
        .map((r) => r.any((e) => e.name != 'none'))
        .listen((online) {
          if (online && _wasOnline == false && _ready) _syncNow();
          _wasOnline = online;
        });
  }

  void _syncNow() {
    unawaited(ref.read(pushControllerProvider.notifier).flush(force: true));
    unawaited(ref.read(syncControllerProvider.notifier).run());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _ready) _syncNow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _push?.cancel();
    _pull?.cancel();
    _conn?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Saat sesi menjadi siap (aplikasi dibuka / kasir baru masuk): kirim & tarik sekarang.
    ref.listen(sessionProvider, (prev, next) {
      final was = prev?.value?.ready ?? false;
      if (!was && (next.value?.ready ?? false)) _syncNow();
    });
    if (!_started && _ready) {
      _started = true;
      // Pembukaan aplikasi dengan sesi yang sudah tersimpan.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ready) _syncNow();
      });
    }
    return widget.child;
  }
}
