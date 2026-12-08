import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/features/shift/shift_views.dart';

void main() {
  testWidgets('dialog kas masuk ditutup lewat back tanpa error controller', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: TextButton(
                key: const Key('open'),
                onPressed: () =>
                    showCashMovementDialog(context, ref, isIn: true),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('movement_amount')), '5000');
    expect(find.byKey(const Key('movement_reason')), findsOneWidget);

    // Tombol back Android = pop rute teratas, saat animasi tutup masih berjalan.
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pop(false);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('movement_amount')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
