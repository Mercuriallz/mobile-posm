import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';
import '../shift/shift_views.dart';
import 'cart_panel.dart';
import 'cart_state.dart';
import 'pos_header.dart';
import 'product_grid.dart';

/// Lebar minimal untuk tata letak tablet landscape (grid + keranjang berdampingan).
const double kTabletBreakpoint = 840;

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  @override
  void initState() {
    super.initState();
    // Sinkron (pull) otomatis saat kasir dibuka bila katalog masih kosong. Tidak memblokir UI;
    // sinkron berkala dan kirim outbox ditangani SyncScheduler.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final count = await ref.read(catalogRepositoryProvider).countProducts();
      if (count == 0 && mounted) {
        await ref.read(syncControllerProvider.notifier).run();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kTabletBreakpoint;
    final shift = ref.watch(openShiftProvider);
    if (shift.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (shift.value == null) return const OpenShiftGate();
    return Scaffold(
      appBar: const PosHeader(),
      body: wide
          ? const Row(
              children: [
                Expanded(child: ProductBrowser()),
                VerticalDivider(width: 1),
                SizedBox(width: 380, child: CartPanel()),
              ],
            )
          : const Column(
              children: [
                Expanded(child: ProductBrowser()),
                _PhoneCartBar(),
              ],
            ),
    );
  }
}

/// HP portrait: bilah ringkas di bawah, ketuk untuk membuka keranjang penuh.
class _PhoneCartBar extends ConsumerWidget {
  const _PhoneCartBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton(
          key: const Key('open_cart'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (_) => FractionallySizedBox(
              heightFactor: 0.92,
              child: Theme(data: theme, child: const CartPanel(inSheet: true)),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart),
              const SizedBox(width: 8),
              Text('Keranjang (${cart.itemCount})'),
              const Spacer(),
              Text(formatRupiah(totals.total)),
            ],
          ),
        ),
      ),
    );
  }
}
