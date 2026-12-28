import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import 'escpos.dart';
import 'printer.dart';
import 'raster.dart';

/// Pilih printer dari daftar perangkat yang sudah dipasangkan, lalu simpan. null bila dibatalkan/gagal.
Future<PrinterDevice?> pickPrinter(BuildContext context) async {
  final container = ProviderScope.containerOf(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final devices = await container.read(receiptPrinterProvider).paired();
    if (!context.mounted) return null;
    final picked = await showModalBottomSheet<PrinterDevice>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          children: [
            if (devices.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada perangkat. Pasangkan printer dulu di pengaturan Bluetooth HP.',
                ),
              ),
            for (final d in devices)
              InfoTile(
                key: Key('printer_${d.address}'),
                icon: Icons.print_outlined,
                title: d.name,
                subtitle: d.address,
                onTap: () => Navigator.pop(ctx, d),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      await container
          .read(sessionRepositoryProvider)
          .savePrinter(picked.address, picked.name);
      container.invalidate(savedPrinterProvider);
    }
    return picked;
  } on PrinterException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return null;
  }
}

/// Hasil cetak untuk ditampilkan pemanggil; null = dibatalkan (tidak memilih printer).
typedef PrintResult = ({bool ok, String message});

Future<PrintResult> _print(
  ProviderContainer container,
  PrinterDevice d,
  List<int> bytes,
) async {
  try {
    await container.read(receiptPrinterProvider).printBytes(d.address, bytes);
    return (ok: true, message: 'Dicetak di ${d.name}.');
  } on PrinterException catch (e) {
    return (ok: false, message: e.message);
  }
}

void showPrintResult(ScaffoldMessengerState messenger, PrintResult? result) {
  if (result == null) return;
  messenger.showSnackBar(SnackBar(content: Text(result.message)));
}

Future<void> printTestPage(BuildContext context) async {
  final container = ProviderScope.containerOf(context);
  final messenger = ScaffoldMessenger.of(context);
  final saved = await container.read(savedPrinterProvider.future);
  if (!context.mounted) return;
  final d = saved ?? await pickPrinter(context);
  if (d == null) return;
  showPrintResult(messenger, await _print(container, d, testPageBytes(d.name)));
}

/// Cetak struk satu order dari data lokal. Meminta memilih printer bila belum ada.
Future<PrintResult?> printOrderReceipt(
  BuildContext context,
  String orderId,
) async {
  final container = ProviderScope.containerOf(context);
  final saved = await container.read(savedPrinterProvider.future);
  if (!context.mounted) return null;
  final d = saved ?? await pickPrinter(context);
  if (d == null) return null;
  final repo = container.read(orderRepositoryProvider);
  final order = await repo.findOrder(orderId);
  if (order == null) return (ok: false, message: 'Transaksi tidak ditemukan.');
  final outlet = await container
      .read(sessionRepositoryProvider)
      .watchActiveOutlet()
      .first;
  final logoUrl = outlet?.logoUrl;
  final logoBytes = logoUrl == null
      ? null
      : await container.read(logoLoaderProvider)(logoUrl);
  final bytes = receiptBytes(
    outletName: outlet?.name ?? '',
    address: outlet?.address,
    phone: outlet?.phone,
    header: outlet?.receiptHeader,
    footer: outlet?.receiptFooter,
    logo: logoBytes == null ? null : rasterize(logoBytes),
    order: order,
    items: await repo.itemsOf(orderId),
    payments: await repo.paymentsOf(orderId),
    refunded: await repo.isRefunded(orderId),
  );
  return _print(container, d, bytes);
}

/// Tombol "Cetak struk" di dialog: berputar selama mencetak (tidak bisa ditekan dua kali) dan menampilkan
/// hasilnya di tempat, karena snackbar tertutup di belakang dialog.
class PrintReceiptButton extends StatefulWidget {
  const PrintReceiptButton({super.key, required this.orderId});
  final String orderId;

  @override
  State<PrintReceiptButton> createState() => _PrintReceiptButtonState();
}

class _PrintReceiptButtonState extends State<PrintReceiptButton> {
  bool _busy = false;
  PrintResult? _result;

  Future<void> _print() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    PrintResult? result;
    try {
      result = await printOrderReceipt(context, widget.orderId);
    } on Object {
      result = (ok: false, message: 'Gagal mencetak struk.');
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _result = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = _result;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          key: const Key('print_receipt'),
          onPressed: _busy ? null : _print,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.print_outlined),
          label: Text(
            _busy
                ? 'Mencetak...'
                : (r?.ok ?? false)
                ? 'Cetak lagi'
                : 'Cetak struk',
          ),
        ),
        if (r != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              r.message,
              key: const Key('print_result'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: r.ok ? successColor : theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
