import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/ids.dart';
import '../../domain/completed_order.dart';
import '../../domain/transaction_calculator.dart';

class SelectedModifier {
  const SelectedModifier({
    required this.optionId,
    required this.groupId,
    required this.name,
    required this.priceDelta,
  });
  final String optionId;
  final String groupId;
  final String name;
  final int priceDelta;
}

class CartLine {
  const CartLine({
    required this.id,
    required this.productId,
    required this.name,
    required this.basePrice,
    this.variantId,
    this.variantName,
    this.modifiers = const [],
    this.qty = 1,
    this.note = '',
    this.discount,
  });

  /// ID baris lokal (UUID v7).
  final String id;
  final String productId;
  final String name;
  final String? variantId;
  final String? variantName;

  /// Harga efektif produk/varian di outlet (belum termasuk modifier).
  final int basePrice;
  final List<SelectedModifier> modifiers;
  final int qty;
  final String note;
  final Discount? discount;

  int get unitPrice =>
      basePrice + modifiers.fold(0, (s, m) => s + m.priceDelta);

  String get detailText =>
      [?variantName, ...modifiers.map((m) => m.name)].join(', ');

  CartLine copyWith({
    int? qty,
    String? note,
    Discount? discount,
    bool clearDiscount = false,
  }) => CartLine(
    id: id,
    productId: productId,
    name: name,
    basePrice: basePrice,
    variantId: variantId,
    variantName: variantName,
    modifiers: modifiers,
    qty: qty ?? this.qty,
    note: note ?? this.note,
    discount: clearDiscount ? null : (discount ?? this.discount),
  );

  /// Baris yang identik (produk, varian, modifier, catatan sama, tanpa diskon) digabung qty-nya.
  bool sameAs(CartLine o) =>
      productId == o.productId &&
      variantId == o.variantId &&
      note == o.note &&
      discount == o.discount &&
      (modifiers.map((m) => m.optionId).toList()..sort()).join(',') ==
          (o.modifiers.map((m) => m.optionId).toList()..sort()).join(',');
}

class CartState {
  const CartState({this.lines = const [], this.orderDiscount});
  final List<CartLine> lines;
  final Discount? orderDiscount;

  int get itemCount => lines.fold(0, (s, l) => s + l.qty);
  bool get isEmpty => lines.isEmpty;

  /// Baris keranjang -> input order (searah dengan hasil kalkulator).
  List<OrderLineInput> toOrderLines() => [
    for (final l in lines)
      OrderLineInput(
        id: l.id,
        productId: l.productId,
        name: l.name,
        variantId: l.variantId,
        variantName: l.variantName,
        unitPrice: l.unitPrice,
        qty: l.qty,
        note: l.note,
        modifiers: [
          for (final m in l.modifiers)
            OrderModifierInput(
              optionId: m.optionId,
              name: m.name,
              priceDelta: m.priceDelta,
            ),
        ],
      ),
  ];
}

class CartController extends Notifier<CartState> {
  @override
  CartState build() => const CartState();

  void add({
    required String productId,
    required String name,
    required int basePrice,
    String? variantId,
    String? variantName,
    List<SelectedModifier> modifiers = const [],
    int qty = 1,
    String note = '',
  }) {
    final line = CartLine(
      id: newId(),
      productId: productId,
      name: name,
      basePrice: basePrice,
      variantId: variantId,
      variantName: variantName,
      modifiers: modifiers,
      qty: qty,
      note: note,
    );
    final i = state.lines.indexWhere(line.sameAs);
    if (i >= 0) {
      final merged = [...state.lines];
      merged[i] = merged[i].copyWith(qty: merged[i].qty + qty);
      state = CartState(lines: merged, orderDiscount: state.orderDiscount);
    } else {
      state = CartState(
        lines: [...state.lines, line],
        orderDiscount: state.orderDiscount,
      );
    }
  }

  void setQty(String lineId, int qty) {
    if (qty <= 0) return remove(lineId);
    state = CartState(
      lines: [
        for (final l in state.lines) l.id == lineId ? l.copyWith(qty: qty) : l,
      ],
      orderDiscount: state.orderDiscount,
    );
  }

  void updateLine(
    String lineId, {
    String? note,
    Discount? discount,
    bool clearDiscount = false,
  }) {
    state = CartState(
      lines: [
        for (final l in state.lines)
          l.id == lineId
              ? l.copyWith(
                  note: note,
                  discount: discount,
                  clearDiscount: clearDiscount,
                )
              : l,
      ],
      orderDiscount: state.orderDiscount,
    );
  }

  void remove(String lineId) {
    state = CartState(
      lines: state.lines.where((l) => l.id != lineId).toList(),
      orderDiscount: state.orderDiscount,
    );
  }

  void setOrderDiscount(Discount? d) =>
      state = CartState(lines: state.lines, orderDiscount: d);

  void clear() => state = const CartState();
}

final cartProvider = NotifierProvider<CartController, CartState>(
  CartController.new,
);

/// Total keranjang memakai kalkulator domain + pengaturan pajak/service outlet aktif.
final cartTotalsProvider = Provider<CalcResult>((ref) {
  final cart = ref.watch(cartProvider);
  final outlet = ref.watch(activeOutletProvider).value;
  if (cart.isEmpty) return CalcResult.empty;
  return TransactionCalculator.calculate(
    CalcInput(
      lines: [
        for (final l in cart.lines)
          CalcLine(unitPrice: l.unitPrice, qty: l.qty, discount: l.discount),
      ],
      orderDiscount: cart.orderDiscount,
      taxBps: outlet?.taxBps ?? 0,
      taxInclusive: outlet?.taxInclusive ?? false,
      serviceBps: outlet?.serviceBps ?? 0,
      // Backend belum punya pengaturan pembulatan outlet -> tanpa pembulatan.
      // TODO: ambil dari outlet.settings bila kontraknya ditambahkan.
    ),
  );
});
