import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/errors/app_exception.dart';
import '../../data/db/app_database.dart';

/// Pilih kasir (dari staf lokal) lalu ketik PIN. Verifikasi PIN dilakukan ONLINE
/// (POST /auth/pin-login); verifikasi offline dengan pinHash belum tersedia.
class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key});

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  StaffMember? _selected;
  String _pin = '';
  bool _busy = false;
  String? _error;

  void _press(String d) {
    if (_busy || _pin.length >= 8) return;
    setState(() {
      _pin += d;
      _error = null;
    });
  }

  void _back() {
    if (_busy || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    final user = _selected;
    if (user == null || _pin.length < 4 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .pinLogin(userId: user.id, pin: _pin);
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _pin = '';
          _error = e.isNetwork
              ? 'Tidak ada koneksi. Masuk dengan PIN butuh internet (verifikasi PIN offline belum tersedia).'
              : e.userMessage.replaceAll(
                  'Email/nomor HP atau kata sandi',
                  'PIN',
                );
          if (e.code == 'INVALID_CREDENTIALS') _error = 'PIN salah.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(staffProvider).value ?? const <StaffMember>[];
    final cashiers = [
      for (final s in staff)
        if (s.isActive && s.pinHash != null) s,
    ];
    final theme = Theme.of(context);
    final session = ref.watch(sessionProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(_selected == null ? 'Pilih kasir' : 'Masukkan PIN'),
        leading: _selected == null
            ? null
            : IconButton(
                key: const Key('pin_back'),
                icon: const Icon(Icons.arrow_back),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _selected = null;
                        _pin = '';
                        _error = null;
                      }),
              ),
        actions: [
          TextButton(
            key: const Key('owner_login'),
            onPressed: () => context.go(Routes.login),
            child: const Text('Pemilik/manajer'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: _selected == null
              ? _picker(cashiers, session?.deviceName, theme)
              : _keypad(theme),
        ),
      ),
    );
  }

  Widget _picker(
    List<StaffMember> cashiers,
    String? deviceName,
    ThemeData theme,
  ) {
    if (cashiers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Belum ada kasir dengan PIN di perangkat ini. Masuk sebagai pemilik/manajer lalu atur PIN staf di dasbor.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => ref.read(syncControllerProvider.notifier).run(),
              child: const Text('Muat ulang'),
            ),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (deviceName != null)
          Text('Perangkat: $deviceName', style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        for (final s in cashiers)
          Card(
            child: ListTile(
              key: Key('staff_${s.id}'),
              minVerticalPadding: 16,
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(s.name),
              subtitle: Text(s.role == 'CASHIER' ? 'Kasir' : s.role),
              onTap: () => setState(() => _selected = s),
            ),
          ),
      ],
    );
  }

  Widget _keypad(ThemeData theme) {
    Widget key(String label, VoidCallback? onTap, {Key? k}) => Padding(
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        width: 88,
        height: 64,
        child: OutlinedButton(
          key: k,
          onPressed: _busy ? null : onTap,
          child: Text(label, style: const TextStyle(fontSize: 24)),
        ),
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_selected!.name, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          Text(
            _pin.isEmpty ? 'PIN' : '•' * _pin.length,
            key: const Key('pin_display'),
            style: theme.textTheme.headlineMedium?.copyWith(letterSpacing: 6),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _error!,
                key: const Key('pin_error'),
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final d in row)
                  key(d, () => _press(d), k: Key('pin_key_$d')),
              ],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              key('⌫', _back, k: const Key('pin_backspace')),
              key('0', () => _press('0'), k: const Key('pin_key_0')),
              key(
                'OK',
                _pin.length >= 4 ? _submit : null,
                k: const Key('pin_submit'),
              ),
            ],
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
