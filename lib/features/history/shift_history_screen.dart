import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';
import '../../data/db/app_database.dart';
import '../receipt/send_receipt_dialog.dart';
import 'refund_dialog.dart';

/// Riwayat: transaksi shift berjalan (data lokal). Ketuk transaksi untuk kirim struk atau refund.
class ShiftHistoryScreen extends ConsumerWidget {
  const ShiftHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(openShiftProvider).value;
    final fmt = DateFormat('HH:mm');
    final repo = ref.read(orderRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi shift ini')),
      body: shift == null
          ? const Center(child: Text('Tidak ada shift terbuka.'))
          : StreamBuilder<Set<String>>(
              stream: repo.watchRefundedOrderIds(),
              builder: (context, refundedSnap) {
                final refunded = refundedSnap.data ?? const <String>{};
                return StreamBuilder<List<Order>>(
                  stream: repo.watchOrdersForShift(shift.id),
                  builder: (context, snap) {
                    final orders = snap.data ?? const <Order>[];
                    if (orders.isEmpty) {
                      return const Center(child: Text('Belum ada transaksi.'));
                    }
                    return ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final o = orders[i];
                        final isRefunded = refunded.contains(o.id);
                        return ListTile(
                          key: Key('order_${o.receiptNo}'),
                          title: Text(o.receiptNo),
                          subtitle: Text(
                            fmt.format(o.completedAt.toLocal()) +
                                (isRefunded ? ' · Di-refund' : ''),
                          ),
                          trailing: Text(
                            formatRupiah(o.total),
                            style: isRefunded
                                ? const TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                  )
                                : null,
                          ),
                          onTap: () =>
                              showOrderActions(context, o, refunded: isRefunded),
                        );
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}

/// Aksi untuk satu transaksi: kirim struk, refund.
Future<void> showOrderActions(
  BuildContext context,
  Order order, {
  required bool refunded,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(order.receiptNo),
            subtitle: Text(
              refunded ? 'Sudah di-refund' : formatRupiah(order.total),
            ),
          ),
          ListTile(
            key: const Key('action_send_receipt'),
            leading: const Icon(Icons.send),
            title: const Text('Kirim struk'),
            onTap: () {
              Navigator.pop(sheetContext);
              showSendReceiptDialog(
                context,
                orderId: order.id,
                receiptNo: order.receiptNo,
              );
            },
          ),
          ListTile(
            key: const Key('action_refund'),
            enabled: !refunded,
            leading: const Icon(Icons.undo),
            title: const Text('Refund'),
            subtitle: refunded ? const Text('Sudah di-refund') : null,
            onTap: refunded
                ? null
                : () async {
                    Navigator.pop(sheetContext);
                    final done = await showRefundDialog(context, order);
                    if (done && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Refund berhasil.')),
                      );
                    }
                  },
          ),
        ],
      ),
    ),
  );
}
