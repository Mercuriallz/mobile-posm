import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/domain/completed_order.dart';
import 'package:mobile_pos/domain/shift_summary.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';

void main() {
  final calc = TransactionCalculator.calculate(
    const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 2)], taxBps: 1100),
  ); // total 11.100
  const lines = [
    OrderLineInput(
      id: 'line',
      productId: 'p',
      name: 'Air',
      unitPrice: 5000,
      qty: 2,
    ),
  ];

  CompletedOrder qris({String intent = 'intent-1'}) => CompletedOrder.qris(
    orderId: 'o1',
    paymentId: 'pay1',
    receiptNo: 'KEDA-D1-0001',
    shiftId: 's',
    cashierId: 'u',
    occurredAt: DateTime.utc(2026, 12, 8),
    lines: lines,
    calc: calc,
    qrisIntentId: intent,
  );

  group('order QRIS', () {
    test('satu pembayaran QRIS sebesar total, membawa qrisIntentId, tanpa kembalian', () {
      final o = qris();
      expect(o.payments, hasLength(1));
      final p = o.payments.single;
      expect(p.method, 'QRIS');
      expect(p.amount, calc.total);
      expect(p.qrisIntentId, 'intent-1');
      expect(p.cashReceived, isNull);
      expect(p.changeGiven, isNull);
      expect(o.cashPaid, 0);
    });

    test('payload sinkron memuat qrisIntentId (server menolak QRIS tanpa ini)', () {
      final pay =
          (qris().toPayload()['payments'] as List).single as Map<String, dynamic>;
      expect(pay['method'], 'QRIS');
      expect(pay['qrisIntentId'], 'intent-1');
      expect(pay.containsKey('cashReceived'), isFalse);
    });

    test('tanpa qrisIntentId ditolak sejak di perangkat', () {
      expect(() => qris(intent: ''), throwsStateError);
    });

    test('order tunai tidak membawa qrisIntentId dan cashPaid = total', () {
      final o = CompletedOrder.cash(
        orderId: 'o2',
        paymentId: 'pay2',
        receiptNo: 'KEDA-D1-0002',
        shiftId: 's',
        cashierId: 'u',
        occurredAt: DateTime.utc(2026, 12, 8),
        lines: lines,
        calc: calc,
        cashReceived: 20000,
      );
      final pay = (o.toPayload()['payments'] as List).single as Map<String, dynamic>;
      expect(pay.containsKey('qrisIntentId'), isFalse);
      expect(o.cashPaid, calc.total);
    });
  });

  group('ringkasan shift dengan refund', () {
    ({int total, List<({String method, int amount})> payments}) order(
      int total,
      String method,
    ) => (total: total, payments: [(method: method, amount: total)]);

    test('refund tunai mengurangi uang yang seharusnya ada di laci', () {
      final s = ShiftSummary.compute(
        openingCash: 100000,
        orders: [order(20000, 'CASH')],
        movements: const [],
        refunds: [(amount: 20000, cashAmount: 20000)],
      );
      expect(s.expectedCash, 100000); // +20.000 masuk, -20.000 keluar
      expect(s.refundCash, 20000);
      expect(s.totalSales, 20000); // bruto: order yang di-refund tetap dihitung
      expect(s.refundTotal, 20000);
      expect(s.netSales, 0);
    });

    test('refund order QRIS tidak menyentuh kas tunai tapi mengurangi penjualan bersih', () {
      final s = ShiftSummary.compute(
        openingCash: 0,
        orders: [order(30000, 'QRIS')],
        movements: const [],
        refunds: [(amount: 30000, cashAmount: 0)],
      );
      expect(s.expectedCash, 0);
      expect(s.cashSales, 0);
      expect(s.netSales, 0);
    });

    test('refund order shift lain: hanya refund yang dihitung di shift ini', () {
      final s = ShiftSummary.compute(
        openingCash: 50000,
        orders: const [],
        movements: const [],
        refunds: [(amount: 15000, cashAmount: 15000)],
      );
      expect(s.orderCount, 0);
      expect(s.expectedCash, 35000);
      expect(s.netSales, -15000);
    });

    test('selisih dihitung terhadap seharusnya yang sudah dikurangi refund', () {
      final s = ShiftSummary.compute(
        openingCash: 100000,
        orders: [order(20000, 'CASH')],
        movements: const [],
        refunds: [(amount: 20000, cashAmount: 20000)],
        countedCash: 99000,
      );
      expect(s.difference, -1000);
      expect(s.withCounted(100000).difference, 0);
      expect(s.withCounted(100000).refundCash, 20000);
    });

    test('tanpa refund: perilaku lama tidak berubah', () {
      final s = ShiftSummary.compute(
        openingCash: 100000,
        orders: [order(20000, 'CASH')],
        movements: [(type: 'IN', amount: 5000), (type: 'OUT', amount: 3000)],
      );
      expect(s.expectedCash, 122000);
      expect(s.refundCount, 0);
      expect(s.netSales, 20000);
    });
  });
}
