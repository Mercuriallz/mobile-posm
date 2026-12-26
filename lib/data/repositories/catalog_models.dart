import '../../domain/modifier_rules.dart';

/// Produk siap tampil di grid kasir (sudah memperhitungkan harga/ketersediaan outlet).
/// Status stok menurut server (resep + saldo outlet). Hanya peringatan: produk tetap bisa dijual.
enum StockLevel { low, out }

class SellableProduct {
  const SellableProduct({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.price,
    required this.hasVariants,
    required this.hasModifiers,
    this.maxPrice,
    this.imageUrl,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String? categoryId;

  /// Foto produk (URL publik dari server); null = tampil inisial.
  final String? imageUrl;

  /// Harga efektif (termurah bila ada varian).
  final int price;

  /// Harga tertinggi bila varian berbeda harga (untuk label "mulai dari").
  final int? maxPrice;
  final bool hasVariants;
  final bool hasModifiers;

  /// false = ditandai habis / tidak dijual di outlet ini.
  final bool isAvailable;

  bool get needsConfiguration => hasVariants || hasModifiers;
}

class VariantOption {
  const VariantOption({
    required this.id,
    required this.name,
    required this.price,
  });
  final String id;
  final String name;

  /// Harga efektif di outlet aktif.
  final int price;
}

class ModifierOptionView {
  const ModifierOptionView({
    required this.id,
    required this.name,
    required this.priceDelta,
  });
  final String id;
  final String name;
  final int priceDelta;
}

class ModifierGroupView {
  const ModifierGroupView({
    required this.id,
    required this.name,
    required this.rule,
    required this.options,
  });
  final String id;
  final String name;
  final ModifierGroupRule rule;
  final List<ModifierOptionView> options;
}

class ProductDetailView {
  const ProductDetailView({
    required this.id,
    required this.name,
    required this.basePrice,
    required this.variants,
    required this.modifierGroups,
  });

  final String id;
  final String name;

  /// Harga efektif produk tanpa varian.
  final int basePrice;
  final List<VariantOption> variants;
  final List<ModifierGroupView> modifierGroups;
}
