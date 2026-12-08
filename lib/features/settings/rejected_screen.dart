import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/widgets/ui.dart';

/// Event yang ditolak server. Tersimpan lokal agar tidak hilang diam-diam; owner juga melihatnya
/// lewat GET /sync/rejected.
class RejectedScreen extends ConsumerWidget {
  const RejectedScreen({super.key});

  static const _reasons = {
    'PAYLOAD_INVALID': 'Format data tidak valid',
    'TOTAL_MISMATCH': 'Total tidak cocok dengan rincian',
    'PAYMENT_MISMATCH': 'Pembayaran tidak sama dengan total',
    'PRODUCT_UNKNOWN': 'Produk tidak dikenal server',
    'DUPLICATE_RECEIPT': 'Nomor struk sudah dipakai',
    'SHIFT_NOT_FOUND': 'Shift tidak ditemukan di server',
    'SHIFT_ALREADY_CLOSED': 'Shift sudah ditutup di server',
    'DUPLICATE': 'Data ganda',
    'INTERNAL_ERROR': 'Kesalahan server',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(rejectedEventsProvider).value ?? const [];
    final fmt = DateFormat('d MMM HH:mm');
    return Scaffold(
      appBar: AppBar(title: const Text('Ditolak server')),
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.check_circle_outline,
              title: 'Tidak ada data ditolak',
              hint: 'Semua data yang dikirim diterima server.',
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final e = list[i];
                String detail = '';
                try {
                  final p = jsonDecode(e.payload) as Map<String, dynamic>;
                  detail =
                      (p['receiptNo'] ?? p['shiftId'] ?? p['movementId'] ?? '')
                          .toString();
                } on Object {
                  // payload tak terbaca: abaikan
                }
                return Card(
                  child: ListTile(
                    leading: IconBadge(
                      Icons.error_outline,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      '${e.type} ${detail.isEmpty ? '' : '• $detail'}',
                    ),
                    subtitle: Text(
                      '${_reasons[e.reason] ?? e.reason ?? 'Ditolak'}'
                      '${e.message == null ? '' : '\n${e.message}'}\n${fmt.format(e.rejectedAt.toLocal())}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
    );
  }
}
