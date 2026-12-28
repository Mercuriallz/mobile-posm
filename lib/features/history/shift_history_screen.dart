import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../printer/printer_actions.dart';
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
          ? const EmptyState(
              icon: Icons.lock_clock,
              title: 'Tidak ada shift terbuka',
            )
          : StreamBuilder<Set<String>>(
              stream: repo.watchRefundedOrderIds(),
              builder: (context, refundedSnap) {
                final refunded = refundedSnap.data ?? const <String>{};
                return StreamBuilder<List<Order>>(
                  stream: repo.watchOrdersForShift(shift.id),
                  builder: (context, snap) {
                    final orders = snap.data ?? const <Order>[];
                    if (orders.isEmpty) {
                      return const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum ada transaksi',
                        hint: 'Transaksi shift ini akan muncul di sini.',
                      );
                    }
                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        16 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final o = orders[i];
                        final isRefunded = refunded.contains(o.id);
                        final theme = Theme.of(context);
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            key: Key('order_${o.receiptNo}'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            title: Text(
                              o.receiptNo,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Row(
                              children: [
                                Text(fmt.format(o.completedAt.toLocal())),
                                if (isRefunded) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.errorContainer,
                                      borderRadius: BorderRadius.circular(
                                        kRadiusS,
                                      ),
                                    ),
                                    child: Text(
                                      'Di-refund',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            theme.colorScheme.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            trailing: Text(
                              formatRupiah(o.total),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontSize: 16,
                                decoration: isRefunded
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            onTap: () => showOrderActions(
                              context,
                              o,
                              refunded: isRefunded,
                            ),
                          ),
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
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.receiptNo,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                Text(
                  refunded ? 'Sudah di-refund' : formatRupiah(order.total),
                  style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          InfoTile(
            key: const Key('action_print_receipt'),
            icon: Icons.print_outlined,
            title: 'Cetak struk',
            onTap: () {
              Navigator.pop(sheetContext);
              final messenger = ScaffoldMessenger.of(context);
              printOrderReceipt(
                context,
                order.id,
              ).then((r) => showPrintResult(messenger, r));
            },
          ),
          InfoTile(
            key: const Key('action_send_receipt'),
            icon: Icons.send_outlined,
            title: 'Kirim struk',
            onTap: () {
              Navigator.pop(sheetContext);
              showSendReceiptDialog(
                context,
                orderId: order.id,
                receiptNo: order.receiptNo,
              );
            },
          ),
          InfoTile(
            key: const Key('action_refund'),
            icon: Icons.undo,
            color: refunded ? null : Theme.of(sheetContext).colorScheme.error,
            title: 'Refund',
            subtitle: refunded ? 'Sudah di-refund' : null,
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
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
