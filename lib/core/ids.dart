import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// ID dibuat di perangkat: UUID v7 (berurutan waktu), sama dengan backend.
String newId() => _uuid.v7();
