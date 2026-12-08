import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/errors/app_exception.dart';
import '../../core/widgets/ui.dart';
import '../../data/api/dtos.dart';

/// Pilih outlet dan beri nama perangkat; memicu POST /devices/register lalu sinkron awal.
class OutletPickerScreen extends ConsumerStatefulWidget {
  const OutletPickerScreen({super.key});

  @override
  ConsumerState<OutletPickerScreen> createState() => _OutletPickerScreenState();
}

class _OutletPickerScreenState extends ConsumerState<OutletPickerScreen> {
  final _deviceName = TextEditingController();
  late Future<List<OutletDto>> _outlets;
  bool _nameLoaded = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _outlets = _load();
    _prefillName();
  }

  Future<List<OutletDto>> _load() => ref.read(backendApiProvider).listOutlets();

  Future<void> _prefillName() async {
    final saved = await ref.read(sessionRepositoryProvider).deviceName();
    if (!mounted) return;
    setState(() {
      _deviceName.text = saved ?? 'Kasir 1';
      _nameLoaded = true;
    });
  }

  @override
  void dispose() {
    _deviceName.dispose();
    super.dispose();
  }

  Future<void> _pick(OutletDto o) async {
    final name = _deviceName.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama perangkat wajib diisi');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .activate(outlet: o, deviceName: name);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.userMessage);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih outlet'),
        actions: [
          TextButton(
            onPressed: () => ref.read(sessionProvider.notifier).logout(),
            child: const Text('Keluar'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_nameLoaded)
                  TextField(
                    key: const Key('device_name'),
                    controller: _deviceName,
                    decoration: const InputDecoration(
                      labelText: 'Nama perangkat',
                      helperText:
                          'Hanya tersimpan di perangkat ini, mis. "Kasir 1".',
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 16),
                Text('Outlet', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Expanded(
                  child: FutureBuilder<List<OutletDto>>(
                    future: _outlets,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snap.hasError) {
                        final err = snap.error;
                        final msg = err is AppException
                            ? err.userMessage
                            : 'Gagal memuat outlet.';
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(msg, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: () =>
                                    setState(() => _outlets = _load()),
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        );
                      }
                      final list = snap.data!;
                      if (list.isEmpty) {
                        return const EmptyState(
                          icon: Icons.storefront_outlined,
                          title: 'Belum ada outlet untuk akun ini',
                        );
                      }
                      return ListView.separated(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final o = list[i];
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              key: Key('outlet_${o.code}'),
                              minVerticalPadding: 16,
                              leading: const IconBadge(
                                Icons.storefront_outlined,
                              ),
                              title: Text(o.name),
                              subtitle: Text(
                                [
                                  o.code,
                                  if (o.address != null) o.address!,
                                ].join(' • '),
                              ),
                              trailing: _saving
                                  ? null
                                  : const Icon(Icons.chevron_right),
                              onTap: _saving ? null : () => _pick(o),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
