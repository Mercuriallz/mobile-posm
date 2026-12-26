import 'package:intl/intl.dart';

import '../../core/money/rupiah.dart';
import '../../data/db/app_database.dart';

/// Nomor HP untuk wa.me: angka saja dengan kode negara (0812… -> 62812…). null bila bukan nomor yang masuk akal.
String? whatsappNumber(String input) {
  final raw = input.trim();
  if (!RegExp(r'^\+?[0-9 ().-]+$').hasMatch(raw)) return null;
  var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0')) {
    d = '62${d.substring(1)}';
  } else if (d.startsWith('8') && !raw.startsWith('+')) {
    d = '62$d';
  }
  return d.length >= 10 && d.length <= 15 ? d : null;
}

/// wa.me membuka WhatsApp di perangkat dengan teks terisi; pengguna tinggal menekan kirim.
Uri whatsappUri(String number, String text) =>
    Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}');

/// Teks struk dari data lokal (bisa offline). Format mengikuti struk teks backend, tanpa tautan.
String receiptText({
  required String outletName,
  required Order order,
  required List<(OrderItem, List<OrderItemModifier>)> items,
  required List<Payment> payments,
  bool refunded = false,
}) {
  const methods = {'CASH': 'Tunai', 'QRIS': 'QRIS', 'CARD': 'Kartu (EDC)'};
  final lines = <String>[
    '*$outletName*',
    'Struk ${order.receiptNo}',
    DateFormat('dd/MM/yyyy HH:mm').format(order.completedAt.toLocal()),
    '',
  ];
  for (final (item, modifiers) in items) {
    final variant = item.variantName == null ? '' : ' (${item.variantName})';
    lines.add(
      '${item.qty}x ${item.name}$variant  ${formatRupiah(item.lineTotal)}',
    );
    for (final m in modifiers) {
      lines.add('  + ${m.name}');
    }
  }
  lines.add('');
  if (order.discountTotal != 0) {
    lines.add('Diskon: -${formatRupiah(order.discountTotal)}');
  }
  if (order.serviceTotal != 0) {
    lines.add('Service: ${formatRupiah(order.serviceTotal)}');
  }
  if (order.taxTotal != 0) {
    final inclusive = order.taxInclusive ? ' (termasuk)' : '';
    lines.add('Pajak$inclusive: ${formatRupiah(order.taxTotal)}');
  }
  if (order.roundingTotal != 0) {
    lines.add('Pembulatan: ${formatRupiah(order.roundingTotal)}');
  }
  lines.add('*Total: ${formatRupiah(order.total)}*');
  for (final p in payments) {
    lines.add('${methods[p.method] ?? 'Lainnya'}: ${formatRupiah(p.amount)}');
    if (p.changeGiven != null && p.changeGiven! > 0) {
      lines.add('Kembali: ${formatRupiah(p.changeGiven!)}');
    }
  }
  if (refunded) lines.addAll(['', '(Transaksi ini sudah di-refund)']);
  lines.addAll(['', 'Terima kasih!']);
  return lines.join('\n');
}
