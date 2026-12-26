import 'package:mobile_pos/core/errors/app_exception.dart';
import 'package:mobile_pos/data/api/dtos.dart';
import 'package:mobile_pos/data/api/endpoints.dart';
import 'package:mobile_pos/data/api/payment_dtos.dart';
import 'package:mobile_pos/data/api/sync_dtos.dart';
import 'package:mobile_pos/data/repositories/catalog_models.dart';

/// API sinkron palsu: merekam push, menyimulasikan server mati/error/penolakan.
class FakeSyncApi implements SyncApi {
  BootstrapSnapshot? bootstrapResult;
  final List<PullPage> pullPages = [];
  final List<int> pullCursors = [];
  int bootstrapCalls = 0;

  /// Dilempar oleh push bila bukan null (mis. AppException jaringan).
  Object? pushError;
  final List<List<PushEvent>> pushed = [];

  /// Status per id event; default accepted.
  final Map<String, PushResult> overrides = {};

  /// Server sudah pernah menerima id ini -> already_processed.
  final Set<String> seen = {};

  @override
  Future<BootstrapSnapshot> bootstrap(String outletId) async {
    bootstrapCalls++;
    return bootstrapResult!;
  }

  @override
  Future<PullPage> pull({
    required String outletId,
    required int cursor,
    int limit = 500,
  }) async {
    pullCursors.add(cursor);
    return pullPages.removeAt(0);
  }

  @override
  Future<List<PushResult>> push({
    required String deviceId,
    required List<PushEvent> events,
  }) async {
    final err = pushError;
    if (err != null) throw err;
    pushed.add(events);
    return [
      for (final e in events)
        overrides[e.id] ??
            (seen.add(e.id)
                ? const PushResult(status: PushStatus.accepted)
                : const PushResult(status: PushStatus.alreadyProcessed)),
    ];
  }
}

const networkError = AppException(
  code: ErrorCodes.network,
  message: 'Tidak ada koneksi',
);
const serverError = AppException(
  code: 'INTERNAL',
  message: 'boom',
  statusCode: 500,
);
const rateLimited = AppException(
  code: 'RATE_LIMITED',
  message: 'slow down',
  statusCode: 429,
);

/// API pembayaran palsu: skenario tagihan QRIS, refund, dan struk bisa diatur per tes.
class FakePaymentsApi implements PaymentsApi {
  /// Dilempar oleh createQris bila bukan null (mis. [networkError]); dikosongkan oleh tes untuk "pulih".
  Object? createError;
  final List<({String id, String outletId, int amount})> created = [];

  /// Semua id yang dicoba dibuat, termasuk yang gagal (untuk memeriksa pemakaian ulang id saat mengulang).
  final List<String> attemptedIds = [];

  /// Status berurutan yang dikembalikan tiap panggilan qrisStatus (yang terakhir diulang).
  List<QrisStatus> statuses = [QrisStatus.pending];
  Object? statusError;
  int statusCalls = 0;
  int sandboxPayCalls = 0;

  @override
  Future<QrisIntentDto> createQris({
    required String id,
    required String outletId,
    required int amount,
  }) async {
    attemptedIds.add(id);
    final err = createError;
    if (err != null) throw err;
    created.add((id: id, outletId: outletId, amount: amount));
    return _intent(id, amount, QrisStatus.pending);
  }

  @override
  Future<QrisIntentDto> qrisStatus(String id) async {
    statusCalls++;
    final err = statusError;
    if (err != null) throw err;
    final i = (statusCalls - 1).clamp(0, statuses.length - 1);
    final amount = created.isEmpty ? 0 : created.last.amount;
    return _intent(id, amount, statuses[i]);
  }

  @override
  Future<QrisIntentDto> sandboxPay(String id) async {
    sandboxPayCalls++;
    statuses = [QrisStatus.paid];
    return _intent(id, created.last.amount, QrisStatus.paid);
  }

  QrisIntentDto _intent(String id, int amount, QrisStatus s) => QrisIntentDto(
    id: id,
    amount: amount,
    status: s,
    qrString: 'SANDBOX-QRIS|ref-$id|$amount',
    expiresAt: DateTime.now().add(const Duration(minutes: 15)),
  );

  /// Refund: atur [refundError] untuk menolak; kalau tidak, sukses dengan [cashAmount].
  Object? refundError;
  int refundCashAmount = 0;
  final List<Map<String, Object?>> refunds = [];

  @override
  Future<RefundResultDto> refundOrder({
    required String orderId,
    required String approverId,
    required String pin,
    required String reason,
    required String idempotencyKey,
    String? shiftId,
  }) async {
    refunds.add({
      'orderId': orderId,
      'approverId': approverId,
      'pin': pin,
      'reason': reason,
      'key': idempotencyKey,
      'shiftId': shiftId,
    });
    final err = refundError;
    if (err != null) throw err;
    return RefundResultDto(
      id: 'refund-${refunds.length}',
      orderId: orderId,
      amount: 11100,
      cashAmount: refundCashAmount,
    );
  }

  Object? receiptError;
  final List<Map<String, String>> receipts = [];

  @override
  Future<ReceiptSendDto> sendReceipt({
    required String orderId,
    required String target,
    required String idempotencyKey,
  }) async {
    receipts.add({'orderId': orderId, 'target': target, 'key': idempotencyKey});
    final err = receiptError;
    if (err != null) throw err;
    return ReceiptSendDto(channel: 'WHATSAPP', target: '62$target');
  }
}

class FakeStockApi implements StockApi {
  Map<String, StockLevel> statuses = const {};

  /// Dilempar oleh setAvailability bila bukan null.
  Object? error;
  final List<({String productId, bool isAvailable})> calls = [];

  @override
  Future<Map<String, StockLevel>> productStatus(String outletId) async =>
      statuses;

  @override
  Future<OutletPriceDto> setAvailability({
    required String productId,
    required String outletId,
    required bool isAvailable,
  }) async {
    final e = error;
    if (e != null) throw e;
    calls.add((productId: productId, isAvailable: isAvailable));
    return OutletPriceDto(
      id: 'op-$productId',
      outletId: outletId,
      productId: productId,
      isAvailable: isAvailable,
    );
  }
}
