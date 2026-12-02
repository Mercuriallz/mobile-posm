// Aturan pilihan modifier (required/min/max) dan harga efektif per outlet. Dart murni.

class ModifierGroupRule {
  const ModifierGroupRule({
    required this.required,
    required this.minSelect,
    required this.maxSelect,
  });

  final bool required;
  final int minSelect;
  final int maxSelect;

  /// Minimum efektif: grup wajib minimal 1 pilihan walau minSelect 0.
  int get effectiveMin => required && minSelect < 1 ? 1 : minSelect;

  /// Maksimum efektif (minimal sama dengan minimum efektif).
  int get effectiveMax => maxSelect < effectiveMin ? effectiveMin : maxSelect;

  /// Pilihan [count] sah?
  bool isValid(int count) => count >= effectiveMin && count <= effectiveMax;

  /// Masih boleh menambah pilihan?
  bool canSelectMore(int count) => count < effectiveMax;

  /// Teks aturan untuk UI.
  String get hint {
    if (effectiveMax == 1 && effectiveMin == 1) return 'Pilih 1 (wajib)';
    if (effectiveMin == 0) return 'Opsional, maks. $effectiveMax';
    if (effectiveMin == effectiveMax) return 'Pilih $effectiveMin (wajib)';
    return 'Pilih $effectiveMin sampai $effectiveMax';
  }
}

/// Harga & ketersediaan efektif untuk satu outlet.
///
/// Kontrak backend: `price == null` berarti memakai harga dasar; `isAvailable == false`
/// berarti tidak dijual di outlet tersebut. Baris `variantId == null` = tingkat produk.
class OutletOverride {
  const OutletOverride({this.price, this.isAvailable = true});
  final int? price;
  final bool isAvailable;
}

class PriceResolution {
  const PriceResolution({required this.price, required this.isAvailable});
  final int price;
  final bool isAvailable;
}

class CatalogPricing {
  const CatalogPricing._();

  /// Produk tanpa varian: harga produk, dioverride baris tingkat produk.
  static PriceResolution forProduct({
    required int basePrice,
    OutletOverride? productOverride,
  }) {
    return PriceResolution(
      price: productOverride?.price ?? basePrice,
      isAvailable: productOverride?.isAvailable ?? true,
    );
  }

  /// Varian: baris override varian menang; bila tidak ada, harga varian sendiri.
  /// Ketersediaan: varian tidak tersedia bila baris varian ATAU baris produk menyatakan tidak.
  /// (Override harga tingkat produk TIDAK dipakai untuk varian: ambigu di kontrak.)
  static PriceResolution forVariant({
    required int variantPrice,
    OutletOverride? variantOverride,
    OutletOverride? productOverride,
  }) {
    final available =
        (variantOverride?.isAvailable ?? true) &&
        (productOverride?.isAvailable ?? true);
    return PriceResolution(
      price: variantOverride?.price ?? variantPrice,
      isAvailable: available,
    );
  }
}
