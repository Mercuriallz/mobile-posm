import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';

/// Riwayat sederhana: transaksi shift berjalan (data lokal).
class ShiftHistoryScreen extends ConsumerWidget {
  const ShiftHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(openShiftProvider).value;
    final fmt = DateFormat('HH:mm');
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi shift ini')),
      body: shift == null
          ? const Center(child: Text('Tidak ada shift terbuka.'))
          : StreamBuilder(
              stream: ref
                  .read(orderRepositoryProvider)
                  .watchOrdersForShift(shift.id),
              builder: (context, snap) {
                final orders = snap.data ?? const [];
                if (orders.isEmpty) {
                  return const Center(child: Text('Belum ada transaksi.'));
                }
                return ListView.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) => ListTile(
                    title: Text(orders[i].receiptNo),
                    subtitle: Text(fmt.format(orders[i].completedAt.toLocal())),
                    trailing: Text(formatRupiah(orders[i].total)),
                  ),
                );
              },
            ),
    );
  }
}
