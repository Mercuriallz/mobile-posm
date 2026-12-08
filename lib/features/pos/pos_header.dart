import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';

/// Header kasir: nama outlet, pencarian, indikator online/offline & sinkron, menu Pengaturan.
/// Offline hanya DITAMPILKAN; tidak pernah memblokir kasir.
class PosHeader extends ConsumerStatefulWidget implements PreferredSizeWidget {
  const PosHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  ConsumerState<PosHeader> createState() => _PosHeaderState();
}

class _PosHeaderState extends ConsumerState<PosHeader> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outlet = ref.watch(activeOutletProvider).value;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final sync = ref.watch(syncControllerProvider);
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final push = ref.watch(pushControllerProvider);
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return AppBar(
      toolbarHeight: 64,
      titleSpacing: 12,
      title: Row(
        children: [
          if (!narrow) ...[
            Flexible(
              flex: 0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Text(
                  outlet?.name ?? 'Kasir',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                key: const Key('search'),
                controller: _search,
                onChanged: (v) => ref
                    .read(posFilterProvider.notifier)
                    .set(ref.read(posFilterProvider).copyWith(query: v)),
                decoration: InputDecoration(
                  hintText: 'Cari produk',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _search.clear();
                            ref
                                .read(posFilterProvider.notifier)
                                .set(
                                  ref
                                      .read(posFilterProvider)
                                      .copyWith(query: ''),
                                );
                            setState(() {});
                          },
                        ),
                  isDense: true,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        _StatusChip(
          online: online,
          syncing: sync.running,
          syncFailed: sync.error != null,
        ),
        const SizedBox(width: 6),
        _PendingChip(
          count: pending,
          failed: push.error != null,
          compact: narrow,
        ),
        IconButton(
          key: const Key('open_settings'),
          tooltip: 'Pengaturan',
          iconSize: 28,
          onPressed: () => context.push(Routes.settings),
          icon: const Icon(Icons.settings),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.online,
    required this.syncing,
    required this.syncFailed,
  });
  final bool online;
  final bool syncing;
  final bool syncFailed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = online ? Colors.green.shade700 : scheme.error;
    final label = syncing ? 'Sinkron...' : (online ? 'Online' : 'Offline');
    return Semantics(
      label: 'Status koneksi: $label',
      child: Container(
        key: const Key('status_chip'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (syncing)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(
                online ? Icons.cloud_done : Icons.cloud_off,
                size: 16,
                color: color,
              ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            if (syncFailed && !syncing) ...[
              const SizedBox(width: 4),
              Icon(Icons.error_outline, size: 14, color: scheme.error),
            ],
          ],
        ),
      ),
    );
  }
}

/// Jumlah event yang belum terkirim ke server (antrean outbox).
class _PendingChip extends StatelessWidget {
  const _PendingChip({
    required this.count,
    required this.failed,
    required this.compact,
  });
  final bool compact;
  final int count;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = count == 0
        ? Colors.green.shade700
        : (failed ? scheme.error : Colors.orange.shade800);
    return Semantics(
      label: count == 0 ? 'Semua data terkirim' : '$count data belum terkirim',
      child: Container(
        key: const Key('pending_chip'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              count == 0 ? Icons.check_circle_outline : Icons.upload,
              size: 16,
              color: color,
            ),
            if (!(compact && count == 0)) const SizedBox(width: 4),
            Text(
              count == 0
                  ? (compact ? '' : 'Terkirim')
                  : (compact ? '$count' : '$count belum terkirim'),
              key: const Key('pending_text'),
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
