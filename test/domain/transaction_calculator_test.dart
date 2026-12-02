import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';

class _Case {
  _Case(
    this.name,
    this.input, {
    required this.subtotal,
    required this.discount,
    required this.service,
    required this.tax,
    required this.rounding,
    required this.total,
  });
  final String name;
  final CalcInput input;
  final int subtotal;
  final int discount;
  final int service;
  final int tax;
  final int rounding;
  final int total;
}

CalcLine l(int price, int qty, [Discount? d]) =>
    CalcLine(unitPrice: price, qty: qty, discount: d);

void main() {
  final cases = <_Case>[
    _Case(
      'tanpa pajak/diskon',
      CalcInput(lines: [l(18000, 2)]),
      subtotal: 36000,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 36000,
    ),
    _Case(
      'keranjang kosong',
      const CalcInput(lines: []),
      subtotal: 0,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 0,
    ),
    _Case(
      'qty nol = 0',
      CalcInput(lines: [l(18000, 0)], taxBps: 1100),
      subtotal: 0,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 0,
    ),
    _Case(
      'harga nol',
      CalcInput(lines: [l(0, 3)], taxBps: 1100),
      subtotal: 0,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 0,
    ),
    _Case(
      'pajak 11% belum termasuk',
      CalcInput(lines: [l(18000, 2)], taxBps: 1100),
      subtotal: 36000,
      discount: 0,
      service: 0,
      tax: 3960,
      rounding: 0,
      total: 39960,
    ),
    _Case(
      'pajak 11% sudah termasuk',
      CalcInput(lines: [l(111000, 1)], taxBps: 1100, taxInclusive: true),
      subtotal: 111000,
      discount: 0,
      service: 0,
      tax: 11000,
      rounding: 0,
      total: 111000,
    ),
    _Case(
      'service 5% + pajak 11% (pajak atas dasar+service)',
      CalcInput(lines: [l(50000, 2)], serviceBps: 500, taxBps: 1100),
      subtotal: 100000,
      discount: 0,
      service: 5000,
      tax: 11550,
      rounding: 0,
      total: 116550,
    ),
    _Case(
      'inklusif + service',
      CalcInput(
        lines: [l(100000, 1)],
        serviceBps: 500,
        taxBps: 1100,
        taxInclusive: true,
      ),
      subtotal: 100000,
      discount: 0,
      service: 5000,
      tax: 10405,
      rounding: 0,
      total: 105000,
    ),
    _Case(
      'diskon item persen 10% + diskon transaksi nominal',
      CalcInput(
        lines: [l(20000, 1, const Discount.percent(1000))],
        orderDiscount: const Discount.amount(1000),
      ),
      subtotal: 20000,
      discount: 3000,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 17000,
    ),
    _Case(
      'diskon transaksi persen 10%',
      CalcInput(
        lines: [l(10000, 3)],
        orderDiscount: const Discount.percent(1000),
      ),
      subtotal: 30000,
      discount: 3000,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 27000,
    ),
    _Case(
      'diskon dikenai pajak setelah diskon',
      CalcInput(
        lines: [l(100000, 1)],
        orderDiscount: const Discount.amount(10000),
        taxBps: 1100,
      ),
      subtotal: 100000,
      discount: 10000,
      service: 0,
      tax: 9900,
      rounding: 0,
      total: 99900,
    ),
    _Case(
      'diskon nominal melebihi bruto dibatasi',
      CalcInput(
        lines: [l(20000, 1, const Discount.amount(50000))],
        taxBps: 1100,
      ),
      subtotal: 20000,
      discount: 20000,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 0,
    ),
    _Case(
      'diskon transaksi 100%',
      CalcInput(
        lines: [l(7500, 2)],
        orderDiscount: const Discount.percent(10000),
      ),
      subtotal: 15000,
      discount: 15000,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 0,
    ),
    _Case(
      'pembulatan terdekat 100 (naik)',
      CalcInput(
        lines: [l(18000, 2)],
        taxBps: 1100,
        rounding: const RoundingRule(step: 100),
      ),
      subtotal: 36000,
      discount: 0,
      service: 0,
      tax: 3960,
      rounding: 40,
      total: 40000,
    ),
    _Case(
      'pembulatan terdekat 100 (turun)',
      CalcInput(lines: [l(10049, 1)], rounding: const RoundingRule(step: 100)),
      subtotal: 10049,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: -49,
      total: 10000,
    ),
    _Case(
      'pembulatan tepat di tengah naik',
      CalcInput(lines: [l(39950, 1)], rounding: const RoundingRule(step: 100)),
      subtotal: 39950,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: 50,
      total: 40000,
    ),
    _Case(
      'pembulatan ke bawah 1000',
      CalcInput(
        lines: [l(39960, 1)],
        rounding: const RoundingRule(step: 1000, mode: RoundingMode.down),
      ),
      subtotal: 39960,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: -960,
      total: 39000,
    ),
    _Case(
      'pembulatan ke atas 500',
      CalcInput(
        lines: [l(10001, 1)],
        rounding: const RoundingRule(step: 500, mode: RoundingMode.up),
      ),
      subtotal: 10001,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: 499,
      total: 10500,
    ),
    _Case(
      'sudah kelipatan -> tanpa selisih',
      CalcInput(lines: [l(10000, 1)], rounding: const RoundingRule(step: 500)),
      subtotal: 10000,
      discount: 0,
      service: 0,
      tax: 0,
      rounding: 0,
      total: 10000,
    ),
    _Case(
      'pajak desimal 2,5% (250 bps) setengah ke atas',
      CalcInput(lines: [l(10100, 1)], taxBps: 250),
      subtotal: 10100,
      discount: 0,
      service: 0,
      tax: 253,
      rounding: 0,
      total: 10353,
    ),
    _Case(
      'angka besar 3 triliun, pajak 11%',
      CalcInput(lines: [l(1000000000000, 3)], taxBps: 1100),
      subtotal: 3000000000000,
      discount: 0,
      service: 0,
      tax: 330000000000,
      rounding: 0,
      total: 3330000000000,
    ),
    _Case(
      'angka besar dengan diskon persen dan service',
      CalcInput(
        lines: [l(999999999999, 1)],
        orderDiscount: const Discount.percent(500),
        serviceBps: 1000,
      ),
      // diskon 5% = 49999999999,95 -> 50000000000; base 949999999999; service 94999999999,9 -> 95000000000
      subtotal: 999999999999,
      discount: 50000000000,
      service: 95000000000,
      tax: 0,
      rounding: 0,
      total: 1044999999999,
    ),
  ];

  group('TransactionCalculator.calculate', () {
    for (final c in cases) {
      test(c.name, () {
        final r = TransactionCalculator.calculate(c.input);
        expect(r.subtotal, c.subtotal, reason: 'subtotal');
        expect(r.discountTotal, c.discount, reason: 'diskon');
        expect(r.service, c.service, reason: 'service');
        expect(r.tax, c.tax, reason: 'pajak');
        expect(r.rounding, c.rounding, reason: 'pembulatan');
        expect(r.total, c.total, reason: 'total');
        expect(r.total, r.totalBeforeRounding + r.rounding);
      });
    }

    test('rincian per baris', () {
      final r = TransactionCalculator.calculate(
        CalcInput(
          lines: [l(10000, 2, const Discount.amount(5000)), l(3000, 1)],
        ),
      );
      expect(r.lines[0].gross, 20000);
      expect(r.lines[0].discount, 5000);
      expect(r.lines[0].net, 15000);
      expect(r.lines[1].net, 3000);
    });
  });

  group('nilai tidak sah', () {
    test('harga negatif ditolak', () {
      expect(
        () => TransactionCalculator.calculate(CalcInput(lines: [l(-1, 1)])),
        throwsArgumentError,
      );
    });
    test('qty negatif ditolak', () {
      expect(
        () => TransactionCalculator.calculate(CalcInput(lines: [l(1000, -1)])),
        throwsArgumentError,
      );
    });
    test('diskon negatif ditolak', () {
      expect(
        () => TransactionCalculator.calculate(
          CalcInput(lines: [l(1000, 1, const Discount.amount(-5))]),
        ),
        throwsArgumentError,
      );
    });
    test('pajak/service negatif ditolak', () {
      expect(
        () => TransactionCalculator.calculate(
          CalcInput(lines: [l(1000, 1)], taxBps: -1),
        ),
        throwsArgumentError,
      );
      expect(
        () => TransactionCalculator.calculate(
          CalcInput(lines: [l(1000, 1)], serviceBps: -1),
        ),
        throwsArgumentError,
      );
    });
    test('step pembulatan harus > 0', () {
      expect(() => const RoundingRule(step: 0).apply(100), throwsArgumentError);
    });
  });

  group('percentOf', () {
    final table = <(int, int, int)>[
      (0, 1100, 0),
      (1, 5000, 1), // 0,5 -> 1
      (5, 5000, 3), // 2,5 -> 3
      (10000, 1100, 1100),
      (99, 1100, 11), // 10,89 -> 11
      (
        9223372036854775 ~/ 2,
        10000,
        9223372036854775 ~/ 2,
      ), // 100% tidak overflow
    ];
    for (final (amount, bps, expected) in table) {
      test(
        '$amount x $bps bps = $expected',
        () => expect(percentOf(amount, bps), expected),
      );
    }
    test('percentToBps', () {
      expect(percentToBps(11), 1100);
      expect(percentToBps(2.5), 250);
      expect(percentToBps(0), 0);
    });
  });

  group('CashCalculator', () {
    test('kembalian', () {
      final r = CashCalculator.compute(total: 39960, tendered: 50000);
      expect(r.isEnough, isTrue);
      expect(r.change, 10040);
      expect(r.shortfall, 0);
    });
    test('uang pas', () {
      final r = CashCalculator.compute(
        total: 39960,
        tendered: CashCalculator.exact(39960),
      );
      expect(r.change, 0);
      expect(r.isEnough, isTrue);
    });
    test('uang kurang', () {
      final r = CashCalculator.compute(total: 39960, tendered: 30000);
      expect(r.isEnough, isFalse);
      expect(r.change, 0);
      expect(r.shortfall, 9960);
    });
    test('total nol', () {
      final r = CashCalculator.compute(total: 0, tendered: 0);
      expect(r.isEnough, isTrue);
      expect(r.change, 0);
    });
    test('negatif ditolak', () {
      expect(
        () => CashCalculator.compute(total: -1, tendered: 0),
        throwsArgumentError,
      );
      expect(
        () => CashCalculator.compute(total: 0, tendered: -1),
        throwsArgumentError,
      );
    });
    test('saran nominal cepat', () {
      expect(CashCalculator.quickAmounts(39960), [
        39960,
        40000,
        50000,
        100000,
        200000,
      ]);
      expect(CashCalculator.quickAmounts(40000), [
        40000,
        50000,
        100000,
        200000,
      ]);
    });
  });
}
