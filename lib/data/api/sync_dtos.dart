// DTO Tahap 3 (perangkat, sinkron). Ditulis manual (tanpa codegen): bentuknya kecil dan
// respons server tidak dideskripsikan di openapi.json (lihat be-pos/docs/sync-contract.md).

class DeviceDto {
  const DeviceDto({
    required this.id,
    required this.code,
    required this.name,
    required this.outletId,
  });
  final String id;
  final String code;
  final String name;
  final String outletId;

  factory DeviceDto.fromJson(Map<String, dynamic> j) => DeviceDto(
    id: j['id'] as String,
    code: j['code'] as String,
    name: (j['name'] as String?) ?? '',
    outletId: j['outletId'] as String,
  );
}

/// Perubahan tunggal dari GET /sync/pull.
class SyncChange {
  const SyncChange({
    required this.entity,
    required this.op,
    required this.seq,
    required this.data,
  });
  final String entity;

  /// 'upsert' | 'delete'
  final String op;
  final int seq;
  final Map<String, dynamic> data;

  bool get isDelete => op == 'delete';

  factory SyncChange.fromJson(Map<String, dynamic> j) => SyncChange(
    entity: j['entity'] as String,
    op: j['op'] as String,
    seq: (j['seq'] as num).toInt(),
    data: Map<String, dynamic>.from(j['data'] as Map),
  );
}

class PullPage {
  const PullPage({
    required this.changes,
    required this.nextCursor,
    required this.hasMore,
  });
  final List<SyncChange> changes;
  final int nextCursor;
  final bool hasMore;

  factory PullPage.fromJson(Map<String, dynamic> j) => PullPage(
    changes: [
      for (final c in j['changes'] as List<dynamic>)
        SyncChange.fromJson(c as Map<String, dynamic>),
    ],
    nextCursor: (j['nextCursor'] as num).toInt(),
    hasMore: j['hasMore'] as bool,
  );
}

/// Urutan entitas agar bootstrap dan pull konsisten (induk sebelum anak).
const kSyncEntities = <String>[
  'outlet',
  'staff',
  'category',
  'product',
  'variant',
  'modifierGroup',
  'modifierOption',
  'productModifierGroup',
  'outletPrice',
];

class BootstrapSnapshot {
  const BootstrapSnapshot({required this.cursor, required this.byEntity});
  final int cursor;
  final Map<String, List<Map<String, dynamic>>> byEntity;

  factory BootstrapSnapshot.fromJson(Map<String, dynamic> j) =>
      BootstrapSnapshot(
        cursor: (j['cursor'] as num).toInt(),
        byEntity: {
          for (final e in kSyncEntities)
            e: [
              for (final r in (j[e] as List<dynamic>? ?? const []))
                Map<String, dynamic>.from(r as Map),
            ],
        },
      );
}

/// Satu event keluar (isi baris outbox).
class PushEvent {
  const PushEvent({
    required this.id,
    required this.type,
    required this.payload,
    required this.occurredAt,
  });
  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final String occurredAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'payload': payload,
    'occurredAt': occurredAt,
  };
}

enum PushStatus { accepted, alreadyProcessed, rejected, unknown }

class PushResult {
  const PushResult({required this.status, this.reason, this.message});
  final PushStatus status;
  final String? reason;
  final String? message;

  factory PushResult.fromJson(Map<String, dynamic> j) => PushResult(
    status: switch (j['status']) {
      'accepted' => PushStatus.accepted,
      'already_processed' => PushStatus.alreadyProcessed,
      'rejected' => PushStatus.rejected,
      _ => PushStatus.unknown,
    },
    reason: j['reason'] as String?,
    message: j['message'] as String?,
  );
}
