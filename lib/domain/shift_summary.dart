// Ringkasan shift yang dihitung LOKAL dari order & kas lokal.
// Rumus sama dengan server: expected = opening + penjualan tunai + kas masuk - kas keluar;
// difference = counted - expected.

class ShiftSummary {
  const ShiftSummary({
    required this.openingCash,
    required this.cashSales,
    required this.cashIn,
    required this.cashOut,
    required this.orderCount,
    required this.totalSales,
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
  final int? countedCash;

  int get expectedCash => openingCash + cashSales + cashIn - cashOut;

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
    countedCash: counted,
  );

  static ShiftSummary compute({
    required int openingCash,
    required List<({int total, List<({String method, int amount})> payments})>
    orders,
    required List<({String type, int amount})> movements,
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
      countedCash: countedCash,
    );
  }
}
