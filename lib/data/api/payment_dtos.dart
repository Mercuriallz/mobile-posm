// DTO Tahap 5 (QRIS, refund, struk digital). Manual, kecil. Kontrak: be-pos/docs/sync-contract.md.

enum QrisStatus { pending, paid, expired }

/// Tagihan QRIS dinamis di server.
class QrisIntentDto {
  const QrisIntentDto({
    required this.id,
    required this.amount,
    required this.status,
    required this.qrString,
    required this.expiresAt,
  });
  final String id;
  final int amount;
  final QrisStatus status;

  /// Isi QR yang dirender ke layar untuk dipindai pelanggan.
  final String qrString;
  final DateTime expiresAt;

  factory QrisIntentDto.fromJson(Map<String, dynamic> j) => QrisIntentDto(
    id: j['id'] as String,
    amount: (j['amount'] as num).toInt(),
    status: switch (j['status']) {
      'PAID' => QrisStatus.paid,
      'EXPIRED' => QrisStatus.expired,
      _ => QrisStatus.pending,
    },
    qrString: j['qrString'] as String,
    expiresAt: DateTime.parse(j['expiresAt'] as String),
  );
}

/// Hasil refund penuh dari server.
class RefundResultDto {
  const RefundResultDto({
    required this.id,
    required this.orderId,
    required this.amount,
    required this.cashAmount,
  });
  final String id;
  final String orderId;
  final int amount;

  /// Bagian tunai (jumlah pembayaran CASH order asal): uang yang keluar dari laci.
  final int cashAmount;

  factory RefundResultDto.fromJson(Map<String, dynamic> j) => RefundResultDto(
    id: j['id'] as String,
    orderId: j['orderId'] as String,
    amount: (j['amount'] as num).toInt(),
    cashAmount: (j['cashAmount'] as num).toInt(),
  );
}

class ReceiptSendDto {
  const ReceiptSendDto({required this.channel, required this.target});

  /// 'WHATSAPP' | 'EMAIL'
  final String channel;

  /// Tujuan setelah dinormalkan server (nomor HP jadi 62...).
  final String target;

  factory ReceiptSendDto.fromJson(Map<String, dynamic> j) => ReceiptSendDto(
    channel: j['channel'] as String,
    target: j['target'] as String,
  );
}
