import 'package:intl/intl.dart';

import '../../core/money/rupiah.dart';
import '../../data/db/app_database.dart';
import 'raster.dart';

/// Lebar kertas 58 mm dengan font bawaan = 32 karakter.
const kPaperColumns = 32;

/// Penyusun perintah ESC/POS seperlunya untuk struk teks. Hanya ASCII: printer murah tidak mengenal UTF-8.
class EscPos {
  EscPos({this.columns = kPaperColumns}) : _bytes = [0x1B, 0x40]; // ESC @

  final int columns;
  final List<int> _bytes;

  List<int> get bytes => List.unmodifiable(_bytes);

  static String ascii(String s) => s
      .replaceAll(RegExp('[•·]'), '-')
      .replaceAll(RegExp('[‘’]'), "'")
      .replaceAll(RegExp('[“”]'), '"')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '?');

  /// Bungkus per kata; kata yang lebih panjang dari [width] dipotong.
  static List<String> wrap(String text, int width) {
    final out = <String>[];
    var line = '';
    for (var word in ascii(text).split(' ').where((w) => w.isNotEmpty)) {
      while (word.length > width) {
        if (line.isNotEmpty) out.add(line);
        line = '';
        out.add(word.substring(0, width));
        word = word.substring(width);
      }
      if (line.isEmpty) {
        line = word;
      } else if (line.length + 1 + word.length <= width) {
        line = '$line $word';
      } else {
        out.add(line);
        line = word;
      }
    }
    if (line.isNotEmpty) out.add(line);
    return out;
  }

  void _raw(String line) => _bytes.addAll([...line.codeUnits, 0x0A]);

  void _align(int n) => _bytes.addAll([0x1B, 0x61, n]);
  void _bold(bool on) => _bytes.addAll([0x1B, 0x45, on ? 1 : 0]);

  void text(String s, {bool center = false, bool bold = false}) {
    if (center) _align(1);
    if (bold) _bold(true);
    for (final line in s.split('\n')) {
      wrap(line, columns).forEach(_raw);
    }
    if (bold) _bold(false);
    if (center) _align(0);
  }

  /// Kiri-kanan dalam satu baris; bila tidak muat, kanan turun ke baris sendiri (rata kanan).
  void row(String left, String right, {bool bold = false}) {
    final l = ascii(left);
    final r = ascii(right);
    if (bold) _bold(true);
    if (l.length + 1 + r.length <= columns) {
      _raw(l + r.padLeft(columns - l.length));
    } else {
      wrap(l, columns).forEach(_raw);
      _raw(r.padLeft(columns));
    }
    if (bold) _bold(false);
  }

  /// Gambar hitam-putih di tengah (perintah raster GS v 0).
  void image(RasterImage img) {
    _align(1);
    _bytes.addAll([
      0x1D, 0x76, 0x30, 0, //
      img.widthBytes & 0xFF, img.widthBytes >> 8,
      img.height & 0xFF, img.height >> 8,
      ...img.data,
    ]);
    _align(0);
  }

  void divider() => _raw('-' * columns);

  /// Dorong kertas melewati tempat sobek (printer portabel tanpa pemotong).
  void feed([int lines = 3]) => _bytes.addAll([0x1B, 0x64, lines]);
}

List<int> testPageBytes(String printerName) {
  final p = EscPos()
    ..text('TES CETAK', center: true, bold: true)
    ..text(printerName, center: true)
    ..divider()
    ..text('12345678901234567890123456789012')
    ..row('Kopi Susu', 'Rp 18.000')
    ..row('Total', 'Rp 18.000', bold: true)
    ..divider()
    ..text('Printer siap dipakai', center: true)
    ..feed();
  return p.bytes;
}

/// Struk dari data lokal, jadi bisa dicetak saat offline.
List<int> receiptBytes({
  required String outletName,
  required Order order,
  required List<(OrderItem, List<OrderItemModifier>)> items,
  required List<Payment> payments,
  bool refunded = false,
  String? address,
  String? phone,
  String? header,
  String? footer,
  RasterImage? logo,
}) {
  bool filled(String? s) => s != null && s.trim().isNotEmpty;
  const methods = {'CASH': 'Tunai', 'QRIS': 'QRIS', 'CARD': 'Kartu (EDC)'};
  final p = EscPos();
  if (logo != null) p.image(logo);
  p.text(outletName, center: true, bold: true);
  if (filled(address)) p.text(address!, center: true);
  if (filled(phone)) p.text(phone!, center: true);
  if (filled(header)) p.text(header!, center: true);
  p
    ..divider()
    ..text(order.receiptNo, center: true)
    ..text(
      DateFormat('dd/MM/yyyy HH:mm').format(order.completedAt.toLocal()),
      center: true,
    )
    ..divider();
  for (final (item, modifiers) in items) {
    final variant = item.variantName == null ? '' : ' (${item.variantName})';
    p.text('${item.name}$variant');
    for (final m in modifiers) {
      p.text('+ ${m.name}');
    }
    p.row(
      '  ${item.qty} x ${formatRupiah(item.unitPrice)}',
      formatRupiah(item.lineTotal),
    );
  }
  p.divider();
  p.row('Subtotal', formatRupiah(order.subtotal));
  if (order.discountTotal != 0) {
    p.row('Diskon', '-${formatRupiah(order.discountTotal)}');
  }
  if (order.serviceTotal != 0) {
    p.row('Service', formatRupiah(order.serviceTotal));
  }
  if (order.taxTotal != 0) {
    p.row(
      order.taxInclusive ? 'Pajak (termasuk)' : 'Pajak',
      formatRupiah(order.taxTotal),
    );
  }
  if (order.roundingTotal != 0) {
    p.row('Pembulatan', formatRupiah(order.roundingTotal));
  }
  p.row('TOTAL', formatRupiah(order.total), bold: true);
  for (final pay in payments) {
    p.row(
      methods[pay.method] ?? 'Lainnya',
      formatRupiah(pay.cashReceived ?? pay.amount),
    );
    if (pay.changeGiven != null) {
      p.row('Kembali', formatRupiah(pay.changeGiven!));
    }
  }
  if (refunded) p.text('*** SUDAH DI-REFUND ***', center: true, bold: true);
  p
    ..divider()
    ..text(filled(footer) ? footer! : 'Terima kasih!', center: true)
    ..feed();
  return p.bytes;
}
