import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/domain/modifier_rules.dart';

void main() {
  group('ModifierGroupRule', () {
    final table = <(String, ModifierGroupRule, Map<int, bool>)>[
      (
        'wajib pilih 1',
        const ModifierGroupRule(required: true, minSelect: 1, maxSelect: 1),
        {0: false, 1: true, 2: false},
      ),
      (
        'opsional maks 2',
        const ModifierGroupRule(required: false, minSelect: 0, maxSelect: 2),
        {0: true, 1: true, 2: true, 3: false},
      ),
      (
        'wajib tapi minSelect 0 -> minimal 1',
        const ModifierGroupRule(required: true, minSelect: 0, maxSelect: 3),
        {0: false, 1: true, 3: true, 4: false},
      ),
      (
        'min 2 maks 3',
        const ModifierGroupRule(required: false, minSelect: 2, maxSelect: 3),
        {0: false, 1: false, 2: true, 3: true},
      ),
      (
        'maks < min dianggap = min',
        const ModifierGroupRule(required: true, minSelect: 2, maxSelect: 1),
        {1: false, 2: true, 3: false},
      ),
    ];
    for (final (name, rule, expectations) in table) {
      test(name, () {
        expectations.forEach(
          (count, ok) =>
              expect(rule.isValid(count), ok, reason: 'count=$count'),
        );
      });
    }

    test('hint', () {
      expect(
        const ModifierGroupRule(
          required: true,
          minSelect: 1,
          maxSelect: 1,
        ).hint,
        'Pilih 1 (wajib)',
      );
      expect(
        const ModifierGroupRule(
          required: false,
          minSelect: 0,
          maxSelect: 2,
        ).hint,
        'Opsional, maks. 2',
      );
    });
  });

  group('CatalogPricing', () {
    test('produk: harga dasar bila tidak ada override', () {
      final r = CatalogPricing.forProduct(basePrice: 18000);
      expect(r.price, 18000);
      expect(r.isAvailable, isTrue);
    });
    test('produk: price null = pakai harga dasar', () {
      final r = CatalogPricing.forProduct(
        basePrice: 18000,
        productOverride: const OutletOverride(),
      );
      expect(r.price, 18000);
    });
    test('produk: override harga & tidak tersedia', () {
      expect(
        CatalogPricing.forProduct(
          basePrice: 18000,
          productOverride: const OutletOverride(price: 19000),
        ).price,
        19000,
      );
      expect(
        CatalogPricing.forProduct(
          basePrice: 18000,
          productOverride: const OutletOverride(isAvailable: false),
        ).isAvailable,
        isFalse,
      );
    });
    test('varian: override varian menang, override harga produk diabaikan', () {
      final r = CatalogPricing.forVariant(
        variantPrice: 23000,
        variantOverride: const OutletOverride(price: 25000),
        productOverride: const OutletOverride(price: 1),
      );
      expect(r.price, 25000);
      final r2 = CatalogPricing.forVariant(
        variantPrice: 23000,
        productOverride: const OutletOverride(price: 1),
      );
      expect(r2.price, 23000);
    });
    test('varian: tidak tersedia bila produk atau varian dimatikan', () {
      expect(
        CatalogPricing.forVariant(
          variantPrice: 1,
          productOverride: const OutletOverride(isAvailable: false),
        ).isAvailable,
        isFalse,
      );
      expect(
        CatalogPricing.forVariant(
          variantPrice: 1,
          variantOverride: const OutletOverride(isAvailable: false),
        ).isAvailable,
        isFalse,
      );
    });
  });
}
