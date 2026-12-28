import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../history/shift_history_screen.dart';
import '../printer/printer_actions.dart';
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
    final spinner = const SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 3),
    );
    final err = theme.colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          const SizedBox(height: 12),
          SectionCard(
            children: [
              InfoTile(
                icon: Icons.storefront_outlined,
                title: outlet?.name ?? '-',
                subtitle:
                    '${session?.deviceName ?? '-'} (${session?.deviceCode ?? '-'}) • '
                    'Kasir: ${session?.user?.name ?? '-'}',
              ),
              if (outlet != null)
                InfoTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'Pajak & service',
                  subtitle:
                      'Pajak ${_pct(outlet.taxBps)}% (${outlet.taxInclusive ? 'sudah termasuk harga' : 'belum termasuk harga'}) • '
                      'Service ${_pct(outlet.serviceBps)}%',
                ),
            ],
          ),
          if (shift != null) ...[
            const SectionLabel('Shift'),
            SectionCard(
              children: [
                InfoTile(
                  icon: Icons.schedule,
                  title: 'Shift berjalan',
                  subtitle: 'Dibuka ${fmt.format(shift.openedAt.toLocal())}',
                  color: successColor,
                ),
                InfoTile(
                  key: const Key('cash_in'),
                  icon: Icons.add_circle_outline,
                  title: 'Kas masuk',
                  onTap: () => showCashMovementDialog(context, ref, isIn: true),
                ),
                InfoTile(
                  key: const Key('cash_out'),
                  icon: Icons.remove_circle_outline,
                  title: 'Kas keluar',
                  onTap: () =>
                      showCashMovementDialog(context, ref, isIn: false),
                ),
                InfoTile(
                  key: const Key('shift_history'),
                  icon: Icons.history,
                  title: 'Riwayat transaksi shift ini',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ShiftHistoryScreen(),
                    ),
                  ),
                ),
                InfoTile(
                  key: const Key('close_shift_tile'),
                  icon: Icons.lock_outline,
                  title: 'Tutup shift',
                  onTap: () => context.push(Routes.closeShift),
                ),
              ],
            ),
          ],
          const SectionLabel('Printer'),
          SectionCard(
            children: [
              InfoTile(
                key: const Key('printer_tile'),
                icon: Icons.print_outlined,
                title:
                    ref.watch(savedPrinterProvider).value?.name ??
                    'Belum ada printer',
                subtitle: 'Ketuk untuk memilih printer struk (58 mm)',
                onTap: () => pickPrinter(context),
                trailing: FilledButton.tonal(
                  key: const Key('printer_test'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(72, 44),
                  ),
                  onPressed: () => printTestPage(context),
                  child: const Text('Tes'),
                ),
              ),
            ],
          ),
          const SectionLabel('Sinkron'),
          SectionCard(
            children: [
              InfoTile(
                icon: Icons.cloud_upload_outlined,
                color: pending == 0 ? successColor : warningColor,
                title: pending == 0
                    ? 'Semua data sudah terkirim'
                    : '$pending data belum terkirim',
                subtitle:
                    push.error ??
                    (push.lastSuccessAt == null
                        ? 'Dikirim otomatis saat online.'
                        : 'Terakhir: ${fmt.format(push.lastSuccessAt!.toLocal())}'),
                subtitleColor: push.error != null ? err : null,
                trailing: push.running
                    ? spinner
                    : FilledButton.tonal(
                        key: const Key('push_now'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(72, 44),
                        ),
                        onPressed: () => ref
                            .read(pushControllerProvider.notifier)
                            .flush(force: true),
                        child: const Text('Kirim'),
                      ),
              ),
              InfoTile(
                key: const Key('rejected_tile'),
                icon: Icons.report_problem_outlined,
                color: rejected.isEmpty ? theme.colorScheme.outline : err,
                title: rejected.isEmpty
                    ? 'Tidak ada data ditolak server'
                    : '${rejected.length} data ditolak server',
                subtitle: rejected.isEmpty
                    ? null
                    : 'Ketuk untuk melihat alasan',
                onTap: rejected.isEmpty
                    ? null
                    : () => context.push(Routes.rejected),
              ),
              InfoTile(
                icon: Icons.sync,
                title: 'Sinkron data master',
                subtitle:
                    sync.error ??
                    (sync.report != null
                        ? 'Selesai: ${sync.report!.changes} perubahan'
                        : (last == null
                              ? 'Belum pernah sinkron'
                              : 'Terakhir: ${fmt.format(last.toLocal())}')),
                subtitleColor: sync.error != null ? err : null,
                trailing: sync.running
                    ? spinner
                    : FilledButton.tonal(
                        key: const Key('sync_now'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(72, 44),
                        ),
                        onPressed: () =>
                            ref.read(syncControllerProvider.notifier).run(),
                        child: const Text('Sinkron'),
                      ),
              ),
            ],
          ),
          const SectionLabel('Akun'),
          SectionCard(
            children: [
              if (session?.user?.isOwnerOrManager ?? false)
                InfoTile(
                  key: const Key('change_outlet'),
                  icon: Icons.swap_horiz,
                  title: 'Ganti outlet / aktivasi ulang',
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
              InfoTile(
                key: const Key('logout'),
                icon: Icons.logout,
                color: err,
                title: 'Keluar',
                subtitle: pending > 0
                    ? 'Data belum terkirim akan dicoba dikirim dulu.'
                    : null,
                onTap: () async {
                  await ref.read(sessionProvider.notifier).logout();
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              '${config.name} • ${config.baseUrl}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _pct(int bps) =>
      bps % 100 == 0 ? '${bps ~/ 100}' : (bps / 100).toStringAsFixed(2);
}
