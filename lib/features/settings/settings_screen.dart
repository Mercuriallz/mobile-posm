import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/errors/app_exception.dart';
import '../history/shift_history_screen.dart';
import '../shift/shift_views.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(sessionProvider).value;
    final outlet = ref.watch(activeOutletProvider).value;
    final sync = ref.watch(syncControllerProvider);
    final push = ref.watch(pushControllerProvider);
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final rejected = ref.watch(rejectedEventsProvider).value ?? const [];
    final shift = ref.watch(openShiftProvider).value;
    final last = ref.watch(lastCatalogSyncProvider).value;
    final theme = Theme.of(context);
    final fmt = DateFormat('d MMM yyyy HH:mm');
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.store),
            title: Text(outlet?.name ?? '-'),
            subtitle: Text(
              'Perangkat: ${session?.deviceName ?? '-'} (${session?.deviceCode ?? '-'}) • '
              'Kasir: ${session?.user?.name ?? '-'}',
            ),
          ),
          if (outlet != null)
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text('Pajak & service'),
              subtitle: Text(
                'Pajak ${_pct(outlet.taxBps)}% (${outlet.taxInclusive ? 'sudah termasuk harga' : 'belum termasuk harga'}) • '
                'Service ${_pct(outlet.serviceBps)}%',
              ),
            ),
          const Divider(),
          if (shift != null) ...[
            ListTile(
              leading: const Icon(Icons.lock_clock),
              title: const Text('Shift berjalan'),
              subtitle: Text('Dibuka ${fmt.format(shift.openedAt.toLocal())}'),
            ),
            ListTile(
              key: const Key('cash_in'),
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Kas masuk'),
              onTap: () => showCashMovementDialog(context, ref, isIn: true),
            ),
            ListTile(
              key: const Key('cash_out'),
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('Kas keluar'),
              onTap: () => showCashMovementDialog(context, ref, isIn: false),
            ),
            ListTile(
              key: const Key('shift_history'),
              leading: const Icon(Icons.history),
              title: const Text('Riwayat transaksi shift ini'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ShiftHistoryScreen(),
                ),
              ),
            ),
            ListTile(
              key: const Key('close_shift_tile'),
              leading: const Icon(Icons.lock),
              title: const Text('Tutup shift'),
              onTap: () => context.push(Routes.closeShift),
            ),
            const Divider(),
          ],
          ListTile(
            leading: push.running
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : const Icon(Icons.upload),
            title: Text(
              pending == 0
                  ? 'Semua data sudah terkirim'
                  : '$pending data belum terkirim',
              key: const Key('pending_label'),
            ),
            subtitle: Text(
              push.error ??
                  (push.lastSuccessAt == null
                      ? 'Dikirim otomatis saat online.'
                      : 'Terakhir terkirim: ${fmt.format(push.lastSuccessAt!.toLocal())}'),
              style: push.error != null
                  ? TextStyle(color: theme.colorScheme.error)
                  : null,
            ),
            trailing: FilledButton(
              key: const Key('push_now'),
              style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
              onPressed: push.running
                  ? null
                  : () => ref
                        .read(pushControllerProvider.notifier)
                        .flush(force: true),
              child: const Text('Kirim sekarang'),
            ),
          ),
          ListTile(
            key: const Key('rejected_tile'),
            leading: Icon(
              Icons.report_problem_outlined,
              color: rejected.isEmpty ? null : theme.colorScheme.error,
            ),
            title: Text(
              rejected.isEmpty
                  ? 'Tidak ada data ditolak server'
                  : '${rejected.length} data ditolak server',
            ),
            subtitle: rejected.isEmpty
                ? null
                : const Text('Ketuk untuk melihat alasan'),
            enabled: rejected.isNotEmpty,
            onTap: () => context.push(Routes.rejected),
          ),
          const Divider(),
          ListTile(
            leading: sync.running
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : const Icon(Icons.sync),
            title: const Text('Sinkron data master'),
            subtitle: Text(
              sync.error ??
                  (sync.report != null
                      ? 'Selesai: ${sync.report!.changes} perubahan'
                      : (last == null
                            ? 'Belum pernah sinkron'
                            : 'Terakhir: ${fmt.format(last.toLocal())}')),
              style: sync.error != null
                  ? TextStyle(color: theme.colorScheme.error)
                  : null,
            ),
            trailing: FilledButton(
              key: const Key('sync_now'),
              style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
              onPressed: sync.running
                  ? null
                  : () => ref.read(syncControllerProvider.notifier).run(),
              child: const Text('Sinkron'),
            ),
          ),
          const Divider(),
          if (session?.user?.isOwnerOrManager ?? false)
            ListTile(
              key: const Key('change_outlet'),
              leading: const Icon(Icons.swap_horiz),
              title: const Text('Ganti outlet / aktivasi ulang'),
              onTap: () async {
                try {
                  await ref.read(sessionProvider.notifier).changeOutlet();
                  if (context.mounted) context.go(Routes.outlet);
                } on AppException catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                }
              },
            ),
          ListTile(
            key: const Key('logout'),
            leading: const Icon(Icons.logout),
            title: const Text('Keluar'),
            subtitle: pending > 0
                ? const Text('Data belum terkirim akan dicoba dikirim dulu.')
                : null,
            onTap: () async {
              await ref.read(sessionProvider.notifier).logout();
            },
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '${config.name} • ${config.baseUrl}',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  static String _pct(int bps) =>
      bps % 100 == 0 ? '${bps ~/ 100}' : (bps / 100).toStringAsFixed(2);
}
