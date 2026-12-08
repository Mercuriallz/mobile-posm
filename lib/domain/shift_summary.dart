// Ringkasan shift yang dihitung LOKAL dari order & kas lokal.
// Rumus sama dengan server: expected = opening + penjualan tunai + kas masuk - kas keluar - refund tunai;
// difference = counted - expected.
// Order yang kemudian di-refund tetap dihitung di shift penjualannya (uangnya memang masuk laci saat itu);
// refund dihitung di shift tempat uang dikembalikan.

class ShiftSummary {
  const ShiftSummary({
    required this.openingCash,
    required this.cashSales,
    required this.cashIn,
    required this.cashOut,
    required this.orderCount,
    required this.totalSales,
    this.refundCount = 0,
    this.refundTotal = 0,
    this.refundCash = 0,
    this.countedCash,
  });

  final int openingCash;

  /// Jumlah pembayaran tunai (`payments.amount`, tanpa kembalian).
  final int cashSales;
  final int cashIn;
  final int cashOut;
  final int orderCount;

  /// Total penjualan semua metode.
  final int totalSales;

  /// Refund yang dibayarkan di shift ini (boleh untuk order shift lain).
  final int refundCount;
  final int refundTotal;

  /// Bagian tunai dari refund; mengurangi uang yang seharusnya ada di laci.
  final int refundCash;
  final int? countedCash;

  /// Penjualan bersih: bruto dikurangi refund.
  int get netSales => totalSales - refundTotal;

  int get expectedCash =>
      openingCash + cashSales + cashIn - cashOut - refundCash;

  /// null bila belum dihitung. Negatif = kurang.
  int? get difference =>
      countedCash == null ? null : countedCash! - expectedCash;

  ShiftSummary withCounted(int counted) => ShiftSummary(
    openingCash: openingCash,
    cashSales: cashSales,
    cashIn: cashIn,
    cashOut: cashOut,
    orderCount: orderCount,
    totalSales: totalSales,
    refundCount: refundCount,
    refundTotal: refundTotal,
    refundCash: refundCash,
    countedCash: counted,
  );

  static ShiftSummary compute({
    required int openingCash,
    required List<({int total, List<({String method, int amount})> payments})>
    orders,
    required List<({String type, int amount})> movements,
    List<({int amount, int cashAmount})> refunds = const [],
    int? countedCash,
  }) {
    var cashSales = 0;
    var total = 0;
    for (final o in orders) {
      total += o.total;
      for (final p in o.payments) {
        if (p.method == 'CASH') cashSales += p.amount;
      }
    }
    var cin = 0;
    var cout = 0;
    for (final m in movements) {
      if (m.type == 'IN') cin += m.amount;
      if (m.type == 'OUT') cout += m.amount;
    }
    return ShiftSummary(
      openingCash: openingCash,
      cashSales: cashSales,
      cashIn: cin,
      cashOut: cout,
      orderCount: orders.length,
      totalSales: total,
      refundCount: refunds.length,
      refundTotal: refunds.fold(0, (s, r) => s + r.amount),
      refundCash: refunds.fold(0, (s, r) => s + r.cashAmount),
      countedCash: countedCash,
    );
  }
}
