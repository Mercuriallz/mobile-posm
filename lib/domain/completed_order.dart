// Order selesai dan payload event `order.completed` (Dart murni).
// Aturan angka mengikuti be-pos/docs/sync-contract.md:
//   item.unitPrice = harga satuan akhir (varian + modifier); lineTotal = unitPrice*qty - diskon baris
//   subtotal = sum(unitPrice*qty) (bruto); discountTotal = diskon baris + diskon transaksi
//   total = subtotal - discountTotal + service + (taxInclusive ? 0 : tax) + rounding
//   sum(payments.amount) = total; tunai: cashReceived >= amount, changeGiven = cashReceived - amount
import 'transaction_calculator.dart';

class OrderModifierInput {
  const OrderModifierInput({
    required this.optionId,
    required this.name,
    required this.priceDelta,
  });
  final String optionId;
  final String name;
  final int priceDelta;
}

class OrderLineInput {
  const OrderLineInput({
    required this.id,
    required this.productId,
    required this.name,
    required this.unitPrice,
    required this.qty,
    this.variantId,
    this.variantName,
    this.note = '',
    this.modifiers = const [],
  });
  final String id;
  final String productId;
  final String name;
  final String? variantId;
  final String? variantName;
  final int unitPrice;
  final int qty;
  final String note;
  final List<OrderModifierInput> modifiers;
}

class CompletedItem {
  const CompletedItem({
    required this.input,
    required this.discount,
    required this.lineTotal,
  });
  final OrderLineInput input;
  final int discount;
  final int lineTotal;
}

class CompletedPayment {
  const CompletedPayment({
    required this.id,
    required this.method,
    required this.amount,
    this.cashReceived,
    this.changeGiven,
    this.qrisIntentId,
    this.reference,
  });
  final String id;

  /// CASH | QRIS | CARD | OTHER
  final String method;
  final int amount;
  final int? cashReceived;
  final int? changeGiven;

  /// QRIS: id tagihan yang sudah PAID di server. Wajib untuk metode QRIS (server menolak tanpa ini).
  final String? qrisIntentId;

  /// CARD/OTHER: nomor approval EDC / referensi manual.
  final String? reference;
}

class CompletedOrder {
  const CompletedOrder({
    required this.orderId,
    required this.receiptNo,
    required this.shiftId,
    required this.cashierId,
    required this.occurredAt,
    required this.subtotal,
    required this.discountTotal,
    required this.serviceTotal,
    required this.taxTotal,
    required this.taxInclusive,
    required this.roundingTotal,
    required this.total,
    required this.items,
    required this.payments,
    this.note,
  });

  final String orderId;
  final String receiptNo;
  final String? shiftId;
  final String cashierId;
  final DateTime occurredAt;
  final int subtotal;
  final int discountTotal;
  final int serviceTotal;
  final int taxTotal;
  final bool taxInclusive;
  final int roundingTotal;
  final int total;
  final String? note;
  final List<CompletedItem> items;
  final List<CompletedPayment> payments;

  /// Susun order tunai dari hasil kalkulator. [calc.lines] harus searah dengan [lines].
  /// Melempar [StateError] bila uang diterima kurang atau angka tidak konsisten.
  factory CompletedOrder.cash({
    required String orderId,
    required String paymentId,
    required String receiptNo,
    required String? shiftId,
    required String cashierId,
    required DateTime occurredAt,
    required List<OrderLineInput> lines,
    required CalcResult calc,
    required int cashReceived,
    String? note,
  }) {
    if (lines.isEmpty || lines.length != calc.lines.length) {
      throw StateError('Baris order tidak sesuai hasil hitung');
    }
    if (cashReceived < calc.total) {
      throw StateError('Uang diterima kurang dari total');
    }
    final items = _itemsOf(lines, calc);
    final order = CompletedOrder(
      orderId: orderId,
      receiptNo: receiptNo,
      shiftId: shiftId,
      cashierId: cashierId,
      occurredAt: occurredAt,
      subtotal: calc.subtotal,
      discountTotal: calc.discountTotal,
      serviceTotal: calc.service,
      taxTotal: calc.tax,
      taxInclusive: calc.taxInclusive,
      roundingTotal: calc.rounding,
      total: calc.total,
      note: note,
      items: items,
      payments: [
        CompletedPayment(
          id: paymentId,
          method: 'CASH',
          amount: calc.total,
          cashReceived: cashReceived,
          changeGiven: cashReceived - calc.total,
        ),
      ],
    );
    order.assertConsistent();
    return order;
  }

  /// Order QRIS: seluruh total dibayar lewat satu tagihan QRIS yang sudah lunas di server.
  /// [calc.lines] harus searah dengan [lines]. Melempar [StateError] bila angka tidak konsisten.
  factory CompletedOrder.qris({
    required String orderId,
    required String paymentId,
    required String receiptNo,
    required String? shiftId,
    required String cashierId,
    required DateTime occurredAt,
    required List<OrderLineInput> lines,
    required CalcResult calc,
    required String qrisIntentId,
    String? note,
  }) {
    if (lines.isEmpty || lines.length != calc.lines.length) {
      throw StateError('Baris order tidak sesuai hasil hitung');
    }
    if (qrisIntentId.isEmpty) throw StateError('qrisIntentId wajib untuk QRIS');
    final order = CompletedOrder(
      orderId: orderId,
      receiptNo: receiptNo,
      shiftId: shiftId,
      cashierId: cashierId,
      occurredAt: occurredAt,
      subtotal: calc.subtotal,
      discountTotal: calc.discountTotal,
      serviceTotal: calc.service,
      taxTotal: calc.tax,
      taxInclusive: calc.taxInclusive,
      roundingTotal: calc.rounding,
      total: calc.total,
      note: note,
      items: _itemsOf(lines, calc),
      payments: [
        CompletedPayment(
          id: paymentId,
          method: 'QRIS',
          amount: calc.total,
          qrisIntentId: qrisIntentId,
        ),
      ],
    );
    order.assertConsistent();
    return order;
  }

  static List<CompletedItem> _itemsOf(
    List<OrderLineInput> lines,
    CalcResult calc,
  ) => [
    for (var i = 0; i < lines.length; i++)
      CompletedItem(
        input: lines[i],
        discount: calc.lines[i].discount,
        lineTotal: calc.lines[i].net,
      ),
  ];

  /// Uang tunai yang masuk laci dari order ini (jumlah pembayaran CASH, tanpa kembalian).
  int get cashPaid =>
      payments.where((p) => p.method == 'CASH').fold(0, (s, p) => s + p.amount);

  /// Rumus yang sama dengan pemeriksaan server (TOTAL_MISMATCH / PAYMENT_MISMATCH).
  void assertConsistent() {
    var gross = 0;
    var lineDiscounts = 0;
    for (final it in items) {
      gross += it.input.unitPrice * it.input.qty;
      lineDiscounts += it.discount;
      if (it.lineTotal != it.input.unitPrice * it.input.qty - it.discount) {
        throw StateError('lineTotal tidak konsisten');
      }
    }
    if (subtotal != gross) throw StateError('subtotal tidak konsisten');
    if (discountTotal < lineDiscounts) {
      throw StateError('discountTotal < diskon baris');
    }
    final expected =
        subtotal -
        discountTotal +
        serviceTotal +
        (taxInclusive ? 0 : taxTotal) +
        roundingTotal;
    if (total != expected) {
      throw StateError('total tidak konsisten ($total != $expected)');
    }
    final paid = payments.fold<int>(0, (s, p) => s + p.amount);
    if (paid != total) throw StateError('pembayaran tidak sama dengan total');
  }

  Map<String, dynamic> toPayload() => {
    'orderId': orderId,
    'receiptNo': receiptNo,
    if (shiftId != null) 'shiftId': shiftId,
    'cashierId': cashierId,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    'subtotal': subtotal,
    'discountTotal': discountTotal,
    'serviceTotal': serviceTotal,
    'taxTotal': taxTotal,
    'taxInclusive': taxInclusive,
    'roundingTotal': roundingTotal,
    'total': total,
    if (note != null && note!.isNotEmpty) 'note': note,
    'items': [
      for (final it in items)
        {
          'id': it.input.id,
          'productId': it.input.productId,
          if (it.input.variantId != null) 'variantId': it.input.variantId,
          'name': it.input.name,
          if (it.input.variantName != null) 'variantName': it.input.variantName,
          'unitPrice': it.input.unitPrice,
          'qty': it.input.qty,
          'discount': it.discount,
          'lineTotal': it.lineTotal,
          if (it.input.note.isNotEmpty) 'note': it.input.note,
          'modifiers': [
            for (final m in it.input.modifiers)
              {
                'optionId': m.optionId,
                'name': m.name,
                'priceDelta': m.priceDelta,
              },
          ],
        },
    ],
    'payments': [
      for (final p in payments)
        {
          'id': p.id,
          'method': p.method,
          'amount': p.amount,
          if (p.cashReceived != null) 'cashReceived': p.cashReceived,
          if (p.changeGiven != null) 'changeGiven': p.changeGiven,
          if (p.qrisIntentId != null) 'qrisIntentId': p.qrisIntentId,
          if (p.reference != null) 'reference': p.reference,
        },
    ],
  };
}

/// Nomor struk `{kodeOutlet}-{kodePerangkat}-{urutan}`; urutan diisi nol sampai 4 digit.
String formatReceiptNo({
  required String outletCode,
  required String deviceCode,
  required int sequence,
}) {
  if (sequence < 1) {
    throw ArgumentError.value(sequence, 'sequence', 'Harus >= 1');
  }
  return '$outletCode-$deviceCode-${sequence.toString().padLeft(4, '0')}';
}
