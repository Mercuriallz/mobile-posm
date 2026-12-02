import 'package:mobile_pos/core/errors/app_exception.dart';
import 'package:mobile_pos/data/api/endpoints.dart';
import 'package:mobile_pos/data/api/sync_dtos.dart';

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
