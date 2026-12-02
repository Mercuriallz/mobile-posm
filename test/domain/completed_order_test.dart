import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/domain/completed_order.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';

/// Aturan server (be-pos/docs/sync-contract.md):
///   total = subtotal - discountTotal + service + (taxInclusive ? 0 : tax) + rounding
///   sum(payments.amount) = total; tunai: cashReceived >= amount, changeGiven = cashReceived - amount.
void serverRules(Map<String, dynamic> p) {
  final items = (p['items'] as List).cast<Map<String, dynamic>>();
  final subtotal = items.fold<int>(
    0,
    (s, i) => s + (i['unitPrice'] as int) * (i['qty'] as int),
  );
  final lineDiscounts = items.fold<int>(
    0,
    (s, i) => s + (i['discount'] as int),
  );
  for (final i in items) {
    expect(
      i['lineTotal'],
      (i['unitPrice'] as int) * (i['qty'] as int) - (i['discount'] as int),
    );
  }
  expect(p['subtotal'], subtotal);
  expect(p['discountTotal'], greaterThanOrEqualTo(lineDiscounts));
  final expected =
      (p['subtotal'] as int) -
      (p['discountTotal'] as int) +
      (p['serviceTotal'] as int) +
      ((p['taxInclusive'] as bool) ? 0 : (p['taxTotal'] as int)) +
      (p['roundingTotal'] as int);
  expect(p['total'], expected);
  final pays = (p['payments'] as List).cast<Map<String, dynamic>>();
  expect(pays.fold<int>(0, (s, x) => s + (x['amount'] as int)), p['total']);
  for (final x in pays.where((x) => x['method'] == 'CASH')) {
    expect(x['cashReceived'], greaterThanOrEqualTo(x['amount'] as int));
    expect(x['changeGiven'], (x['cashReceived'] as int) - (x['amount'] as int));
  }
}

CompletedOrder build(List<OrderLineInput> lines, CalcInput input, {int? cash}) {
  final calc = TransactionCalculator.calculate(input);
  return CompletedOrder.cash(
    orderId: 'o1',
    paymentId: 'p1',
    receiptNo: 'KOPI-D1-0001',
    shiftId: 's1',
    cashierId: 'u1',
    occurredAt: DateTime.utc(2026, 12, 2, 3),
    lines: lines,
    calc: calc,
    cashReceived: cash ?? calc.total,
  );
}

OrderLineInput line(
  String id,
  int unit,
  int qty, {
  List<OrderModifierInput> mods = const [],
  String note = '',
}) => OrderLineInput(
  id: id,
  productId: 'prod',
  name: 'Es Teh',
  unitPrice: unit,
  qty: qty,
  modifiers: mods,
  note: note,
);

void main() {
  test('contoh server: diskon baris 2.000, pajak 11% eksklusif, pembulatan -> total 20.000', () {
    // Sama dengan sync.e2e-spec backend: subtotal 20000, diskon 2000, pajak 1980, rounding +20, total 20000.
    final o = build(
      [line('i1', 10000, 2)],
      CalcInput(
        lines: const [
          CalcLine(unitPrice: 10000, qty: 2, discount: Discount.amount(2000)),
        ],
        taxBps: 1100,
        rounding: const RoundingRule(step: 100, mode: RoundingMode.nearest),
      ),
      cash: 50000,
    );
    final p = o.toPayload();
    expect(p['subtotal'], 20000);
    expect(p['discountTotal'], 2000);
    expect(p['taxTotal'], 1980);
    expect(p['roundingTotal'], 20);
    expect(p['total'], 20000);
    expect(((p['items'] as List).first as Map)['lineTotal'], 18000);
    expect((p['payments'] as List).first, containsPair('changeGiven', 30000));
    serverRules(p);
  });

  test('pajak inklusif: tax hanya dirinci, tidak menambah total', () {
    final o = build(
      [line('i1', 11100, 1)],
      const CalcInput(
        lines: [CalcLine(unitPrice: 11100, qty: 1)],
        taxBps: 1100,
        taxInclusive: true,
      ),
    );
    final p = o.toPayload();
    expect(p['taxInclusive'], true);
    expect(p['taxTotal'], 1100);
    expect(p['total'], 11100);
    serverRules(p);
  });

  test('diskon transaksi + diskon baris + service + modifier: discountTotal = keduanya', () {
    final o = build(
      [
        line(
          'i1',
          18500,
          2,
          mods: const [
            OrderModifierInput(
              optionId: 'm1',
              name: 'Extra shot',
              priceDelta: 500,
            ),
          ],
        ),
        line('i2', 5000, 1),
      ],
      const CalcInput(
        lines: [
          CalcLine(unitPrice: 18500, qty: 2, discount: Discount.percent(1000)),
          CalcLine(unitPrice: 5000, qty: 1),
        ],
        orderDiscount: Discount.amount(1000),
        taxBps: 1100,
        serviceBps: 500,
        rounding: RoundingRule(step: 100),
      ),
      cash: 100000,
    );
    final p = o.toPayload();
    // bruto 37.000+5.000; diskon baris 10% dari 37.000 = 3.700; diskon transaksi 1.000.
    expect(p['subtotal'], 42000);
    expect(p['discountTotal'], 4700);
    serverRules(p);
    final mods = ((p['items'] as List).first as Map)['modifiers'] as List;
    expect(mods.single, {
      'optionId': 'm1',
      'name': 'Extra shot',
      'priceDelta': 500,
    });
  });

  test('uang kurang ditolak; field opsional (variantId, note) hanya ada bila terisi', () {
    final calc = TransactionCalculator.calculate(
      const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 1)]),
    );
    expect(
      () => CompletedOrder.cash(
        orderId: 'o',
        paymentId: 'p',
        receiptNo: 'r',
        shiftId: null,
        cashierId: 'u',
        occurredAt: DateTime.utc(2026),
        lines: [line('i', 5000, 1)],
        calc: calc,
        cashReceived: 4999,
      ),
      throwsStateError,
    );
    final p = build([
      line('i', 5000, 1),
    ], const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 1)])).toPayload();
    final item = (p['items'] as List).first as Map;
    expect(item.containsKey('variantId'), isFalse);
    expect(item.containsKey('note'), isFalse);
    expect(p['occurredAt'], '2026-12-02T03:00:00.000Z');
  });

  test('format nomor struk {kodeOutlet}-{kodePerangkat}-{urutan}', () {
    expect(
      formatReceiptNo(outletCode: 'KEDA', deviceCode: 'D1', sequence: 7),
      'KEDA-D1-0007',
    );
    expect(
      formatReceiptNo(outletCode: 'KEDA', deviceCode: 'D1', sequence: 12345),
      'KEDA-D1-12345',
    );
    expect(
      () => formatReceiptNo(outletCode: 'A', deviceCode: 'B', sequence: 0),
      throwsArgumentError,
    );
  });
}
