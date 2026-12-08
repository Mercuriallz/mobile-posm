import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/catalog_models.dart';
import 'cart_state.dart';
import 'product_config_sheet.dart';

/// Chip kategori + grid produk. Data dari Drift (stream), tidak dari API.
class ProductBrowser extends ConsumerWidget {
  const ProductBrowser({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(sellableProductsProvider);
    final sync = ref.watch(syncControllerProvider);
    return Column(
      children: [
        const _CategoryBar(),
        if (sync.error != null)
          MaterialBanner(
            content: Text('Sinkron katalog gagal: ${sync.error}'),
            actions: [
              TextButton(
                onPressed: () =>
                    ref.read(syncControllerProvider.notifier).run(),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        Expanded(
          child: products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Gagal membaca katalog: $e')),
            data: (list) {
              if (list.isEmpty) return _Empty(syncing: sync.running);
              return GridView.builder(
                key: const Key('product_grid'),
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  mainAxisExtent: kProductTileMinHeight + 80,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemCount: list.length,
                itemBuilder: (context, i) => ProductTile(product: list[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.syncing});
  final bool syncing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(posFilterProvider);
    final filtered = filter.query.isNotEmpty || filter.categoryId != null;
    return Center(
      child: syncing
          ? const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Mengambil katalog...'),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  filtered
                      ? 'Produk tidak ditemukan.'
                      : 'Belum ada produk di perangkat ini.',
                ),
                if (!filtered) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () =>
                        ref.read(syncControllerProvider.notifier).run(),
                    child: const Text('Sinkron sekarang'),
                  ),
                ],
              ],
            ),
    );
  }
}

class _CategoryBar extends ConsumerWidget {
  const _CategoryBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final filter = ref.watch(posFilterProvider);
    void select(String? id) => ref
        .read(posFilterProvider.notifier)
        .set(
          id == null
              ? filter.copyWith(clearCategory: true)
              : filter.copyWith(categoryId: id),
        );
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _CategoryChip(
            label: 'Semua',
            selected: filter.categoryId == null,
            onTap: () => select(null),
          ),
          for (final c in cats)
            _CategoryChip(
              label: c.name,
              selected: filter.categoryId == c.id,
              onTap: () => select(c.id),
            ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: selected ? scheme.onPrimary : scheme.onSurface,
          ),
        ),
        selected: selected,
        selectedColor: scheme.primary,
        onSelected: (_) => onTap(),
        side: selected ? BorderSide.none : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}

class ProductTile extends ConsumerWidget {
  const ProductTile({super.key, required this.product});
  final SellableProduct product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final priceText = product.maxPrice != null
        ? 'mulai ${formatRupiah(product.price)}'
        : formatRupiah(product.price);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('product_${product.id}'),
        onTap: () => addProductToCart(context, ref, product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ProductPhoto(
                url: product.imageUrl,
                name: product.name,
                badge: Icon(
                  product.needsConfiguration ? Icons.tune : Icons.add,
                  size: 18,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    priceText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Foto produk dengan cache disk (tetap tampil offline setelah pernah dimuat). Tanpa foto atau gagal
/// dimuat: inisial nama di atas warna lembut. [badge] ditaruh di pojok kanan bawah.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.url,
    required this.name,
    this.badge,
  });
  final String? url;
  final String name;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget placeholder() => ColoredBox(
      color: scheme.primaryContainer.withValues(alpha: 0.55),
      child: Center(
        child: Text(
          name.trim().isEmpty
              ? '?'
              : name.trim().characters.first.toUpperCase(),
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: scheme.onPrimaryContainer.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
    final u = url;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (u == null || u.isEmpty)
          placeholder()
        else
          CachedNetworkImage(
            imageUrl: u,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 150),
            memCacheWidth: 400,
            placeholder: (_, _) => placeholder(),
            errorWidget: (_, _, _) => placeholder(),
          ),
        if (badge != null)
          Positioned(
            right: 8,
            bottom: 8,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: badge,
            ),
          ),
      ],
    );
  }
}

/// Produk sederhana langsung masuk keranjang; yang punya varian/modifier membuka sheet pilihan.
Future<void> addProductToCart(
  BuildContext context,
  WidgetRef ref,
  SellableProduct p,
) async {
  if (!p.needsConfiguration) {
    ref
        .read(cartProvider.notifier)
        .add(productId: p.id, name: p.name, basePrice: p.price);
    return;
  }
  await showProductConfigSheet(context, productId: p.id);
}
