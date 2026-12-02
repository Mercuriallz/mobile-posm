// Kalkulator transaksi: Dart murni (tanpa Flutter/Drift/Dio), semua uang `int` rupiah.
//
// Urutan perhitungan (ASUMSI, cocokkan dengan PRD/backend saat order sungguhan dibangun):
//  1. Tiap baris: bruto = harga satuan x qty; diskon baris (nominal/persen) dibatasi <= bruto.
//  2. Diskon transaksi dihitung dari jumlah setelah diskon baris, dibatasi <= jumlah itu.
//  3. Dasar = jumlah setelah semua diskon.
//  4. Service charge = dasar x service%.
//  5. Pajak:
//     - belum termasuk harga: pajak = (dasar + service) x pajak%, ditambahkan ke total;
//     - sudah termasuk harga : harga sudah memuat pajak; pajak hanya dirinci
//       (bagian pajak dari dasar + service), total = dasar + service.
//  6. Pembulatan total ke kelipatan `step` (mis. 100) sesuai mode; selisihnya
//     dicatat di `rounding`.
// Persentase disimpan dalam basis poin (bps): 11% = 1100, 2,5% = 250. Pembulatan
// persen = setengah ke atas (half-up).

/// Jenis diskon.
enum DiscountType { amount, percent }

/// Diskon nominal (rupiah) atau persen (basis poin, 0..10000).
class Discount {
  const Discount.amount(int rupiah) : this._(DiscountType.amount, rupiah);
  const Discount.percent(int bps) : this._(DiscountType.percent, bps);
  const Discount._(this.type, this.value);

  final DiscountType type;
  final int value;

  /// Nilai diskon atas [base] (selalu 0..base).
  int applyTo(int base) {
    if (value < 0) {
      throw ArgumentError.value(value, 'value', 'Diskon tidak boleh negatif');
    }
    if (base <= 0) return 0;
    final raw = type == DiscountType.amount ? value : percentOf(base, value);
    return raw > base ? base : raw;
  }

  @override
  bool operator ==(Object other) =>
      other is Discount && other.type == type && other.value == value;

  @override
  int get hashCode => Object.hash(type, value);
}

/// Mode pembulatan total.
enum RoundingMode { nearest, up, down }

class RoundingRule {
  const RoundingRule({this.step = 1, this.mode = RoundingMode.nearest});
  static const none = RoundingRule();

  /// Kelipatan pembulatan dalam rupiah (1 = tanpa pembulatan, 100, 500, 1000).
  final int step;
  final RoundingMode mode;

  int apply(int amount) {
    if (step <= 0) throw ArgumentError.value(step, 'step', 'Harus > 0');
    if (step == 1) return amount;
    final rem = amount % step;
    if (rem == 0) return amount;
    final down = amount - rem;
    switch (mode) {
      case RoundingMode.down:
        return down;
      case RoundingMode.up:
        return down + step;
      case RoundingMode.nearest:
        // Tepat di tengah dibulatkan ke atas.
        return rem * 2 >= step ? down + step : down;
    }
  }
}

/// persen basis poin dari [amount], half-up, tanpa risiko overflow pada angka besar.
int percentOf(int amount, int bps) {
  if (amount < 0 || bps < 0) {
    throw ArgumentError('percentOf hanya untuk nilai >= 0');
  }
  final q = amount ~/ 10000;
  final r = amount % 10000;
  return q * bps + (r * bps + 5000) ~/ 10000;
}

/// Konversi persen desimal dari server (11 atau 2.5) ke basis poin. Satu-satunya
/// tempat double dipakai, hanya untuk membaca konfigurasi, bukan uang.
int percentToBps(num percent) => (percent * 100).round();

/// Satu baris keranjang untuk perhitungan.
class CalcLine {
  const CalcLine({required this.unitPrice, required this.qty, this.discount});

  /// Harga satuan termasuk varian + modifier, rupiah.
  final int unitPrice;
  final int qty;
  final Discount? discount;
}

class CalcInput {
  const CalcInput({
    required this.lines,
    this.orderDiscount,
    this.taxBps = 0,
    this.taxInclusive = false,
    this.serviceBps = 0,
    this.rounding = RoundingRule.none,
  });

  final List<CalcLine> lines;
  final Discount? orderDiscount;
  final int taxBps;
  final bool taxInclusive;
  final int serviceBps;
  final RoundingRule rounding;
}

class LineResult {
  const LineResult({required this.gross, required this.discount});
  final int gross;
  final int discount;
  int get net => gross - discount;
}

class CalcResult {
  const CalcResult({
    required this.lines,
    required this.subtotal,
    required this.itemDiscountTotal,
    required this.orderDiscount,
    required this.base,
    required this.service,
    required this.tax,
    required this.taxInclusive,
    required this.totalBeforeRounding,
    required this.rounding,
    required this.total,
  });

  static const empty = CalcResult(
    lines: [],
    subtotal: 0,
    itemDiscountTotal: 0,
    orderDiscount: 0,
    base: 0,
    service: 0,
    tax: 0,
    taxInclusive: false,
    totalBeforeRounding: 0,
    rounding: 0,
    total: 0,
  );

  final List<LineResult> lines;

  /// Jumlah bruto semua baris (sebelum diskon apa pun).
  final int subtotal;
  final int itemDiscountTotal;
  final int orderDiscount;

  /// Dasar setelah semua diskon.
  final int base;
  final int service;

  /// Nilai pajak (bila inklusif: bagian pajak yang sudah ada di dalam harga).
  final int tax;
  final bool taxInclusive;
  final int totalBeforeRounding;

  /// Selisih pembulatan (bisa negatif).
  final int rounding;

  /// Total yang harus dibayar.
  final int total;

  int get discountTotal => itemDiscountTotal + orderDiscount;
}

class TransactionCalculator {
  const TransactionCalculator._();

  static CalcResult calculate(CalcInput input) {
    if (input.taxBps < 0 || input.serviceBps < 0) {
      throw ArgumentError('Pajak/service tidak boleh negatif');
    }
    var subtotal = 0;
    var itemDiscounts = 0;
    final lineResults = <LineResult>[];
    for (final l in input.lines) {
      if (l.unitPrice < 0) {
        throw ArgumentError.value(l.unitPrice, 'unitPrice', 'Harga negatif');
      }
      if (l.qty < 0) throw ArgumentError.value(l.qty, 'qty', 'Qty negatif');
      final gross = l.unitPrice * l.qty;
      final disc = l.discount?.applyTo(gross) ?? 0;
      lineResults.add(LineResult(gross: gross, discount: disc));
      subtotal += gross;
      itemDiscounts += disc;
    }
    final afterItem = subtotal - itemDiscounts;
    final orderDisc = input.orderDiscount?.applyTo(afterItem) ?? 0;
    final base = afterItem - orderDisc;
    final service = percentOf(base, input.serviceBps);

    final int tax;
    final int before;
    if (input.taxInclusive) {
      final taxable = base + service;
      // Bagian pajak di dalam harga: taxable - taxable / (1 + r), half-up.
      final net =
          (taxable * 10000 + (10000 + input.taxBps) ~/ 2) ~/
          (10000 + input.taxBps);
      tax = taxable - net;
      before = taxable;
    } else {
      tax = percentOf(base + service, input.taxBps);
      before = base + service + tax;
    }
    final total = input.rounding.apply(before);
    return CalcResult(
      lines: lineResults,
      subtotal: subtotal,
      itemDiscountTotal: itemDiscounts,
      orderDiscount: orderDisc,
      base: base,
      service: service,
      tax: tax,
      taxInclusive: input.taxInclusive,
      totalBeforeRounding: before,
      rounding: total - before,
      total: total,
    );
  }
}

/// Hasil hitung uang tunai.
class CashResult {
  const CashResult({required this.tendered, required this.total});
  final int tendered;
  final int total;

  bool get isEnough => tendered >= total;

  /// Kembalian (0 bila kurang).
  int get change => isEnough ? tendered - total : 0;

  /// Kekurangan (0 bila cukup).
  int get shortfall => isEnough ? 0 : total - tendered;
}

class CashCalculator {
  const CashCalculator._();

  static CashResult compute({required int total, required int tendered}) {
    if (total < 0 || tendered < 0) {
      throw ArgumentError('Nilai tidak boleh negatif');
    }
    return CashResult(tendered: tendered, total: total);
  }

  /// "Uang pas" = persis total.
  static int exact(int total) => total;

  /// Saran nominal cepat: uang pas, lalu pecahan umum yang >= total (tanpa duplikat).
  static List<int> quickAmounts(int total) {
    const denominations = [5000, 10000, 20000, 50000, 100000, 200000];
    final out = <int>[total];
    for (final d in denominations) {
      final rounded = ((total + d - 1) ~/ d) * d;
      if (rounded > total && !out.contains(rounded)) out.add(rounded);
      if (out.length >= 5) break;
    }
    return out;
  }
}
