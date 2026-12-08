import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/money/rupiah.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../../domain/shift_summary.dart';

/// Pengganti layar kasir saat belum ada shift terbuka: modal awal tunai wajib diisi.
class OpenShiftGate extends ConsumerStatefulWidget {
  const OpenShiftGate({super.key});

  @override
  ConsumerState<OpenShiftGate> createState() => _OpenShiftGateState();
}

class _OpenShiftGateState extends ConsumerState<OpenShiftGate> {
  final _cash = TextEditingController(text: '0');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final user = ref.read(sessionProvider).value?.user;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(shiftRepositoryProvider)
          .open(openingCash: parseRupiah(_cash.text), userId: user.id);
      ref.read(pushControllerProvider.notifier).kick();
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'Gagal membuka shift: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(sessionProvider).value?.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buka shift'),
        actions: [
          IconButton(
            key: const Key('open_settings'),
            tooltip: 'Pengaturan',
            onPressed: () => context.push(Routes.settings),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HeroIcon(Icons.lock_clock),
                const SizedBox(height: 12),
                Text(
                  'Shift belum dibuka',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Hitung uang tunai di laci sebagai modal awal${user == null ? '' : ', ${user.name}'}.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextField(
                  key: const Key('opening_cash'),
                  controller: _cash,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Modal awal tunai',
                    prefixText: 'Rp ',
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
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('open_shift'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: _busy ? null : _open,
                  child: const Text('Buka shift'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kas masuk/keluar dengan alasan. Mengembalikan true bila tersimpan.
Future<bool> showCashMovementDialog(
  BuildContext context,
  WidgetRef ref, {
  required bool isIn,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _CashMovementDialog(isIn: isIn),
  );
  return ok ?? false;
}

/// Pemilik controller teks: dibuang bersama dialog (setelah animasi tutup), bukan oleh pemanggil.
class _CashMovementDialog extends ConsumerStatefulWidget {
  const _CashMovementDialog({required this.isIn});
  final bool isIn;

  @override
  ConsumerState<_CashMovementDialog> createState() =>
      _CashMovementDialogState();
}

class _CashMovementDialogState extends ConsumerState<_CashMovementDialog> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = parseRupiah(_amount.text);
    if (value < 1) return setState(() => _error = 'Jumlah harus lebih dari 0');
    if (_reason.text.trim().isEmpty) {
      return setState(() => _error = 'Alasan wajib diisi');
    }
    final shift = ref.read(openShiftProvider).value;
    final user = ref.read(sessionProvider).value?.user;
    if (shift == null || user == null) {
      return setState(() => _error = 'Shift belum dibuka');
    }
    await ref
        .read(shiftRepositoryProvider)
        .addMovement(
          shiftId: shift.id,
          userId: user.id,
          isIn: widget.isIn,
          amount: value,
          reason: _reason.text,
        );
    ref.read(pushControllerProvider.notifier).kick();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isIn ? 'Kas masuk' : 'Kas keluar'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('movement_amount'),
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Jumlah',
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('movement_reason'),
            controller: _reason,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Alasan'),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('movement_save'),
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _SummaryRows extends StatelessWidget {
  const _SummaryRows(this.s);
  final ShiftSummary s;

  @override
  Widget build(BuildContext context) {
    Widget row(String k, int v, {Key? key, bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null,
            ),
          ),
          Text(
            formatRupiah(v),
            key: key,
            style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null,
          ),
        ],
      ),
    );
    return Column(
      children: [
        row('Modal awal', s.openingCash, key: const Key('sum_opening')),
        row('Penjualan tunai', s.cashSales, key: const Key('sum_cash_sales')),
        row('Kas masuk', s.cashIn, key: const Key('sum_in')),
        row('Kas keluar', s.cashOut, key: const Key('sum_out')),
        if (s.refundCash > 0)
          row('Refund tunai', s.refundCash, key: const Key('sum_refund_cash')),
        const Divider(),
        row(
          'Seharusnya di laci',
          s.expectedCash,
          key: const Key('sum_expected'),
          bold: true,
        ),
        row(
          'Total penjualan (${s.orderCount} transaksi)',
          s.totalSales,
          key: const Key('sum_total_sales'),
        ),
        if (s.refundCount > 0) ...[
          row(
            'Refund (${s.refundCount} transaksi)',
            s.refundTotal,
            key: const Key('sum_refund_total'),
          ),
          row(
            'Penjualan bersih',
            s.netSales,
            key: const Key('sum_net_sales'),
            bold: true,
          ),
        ],
      ],
    );
  }
}

/// Tutup shift: hitung uang di laci, tampilkan ringkasan lokal + selisih.
class CloseShiftScreen extends ConsumerStatefulWidget {
  const CloseShiftScreen({super.key});

  @override
  ConsumerState<CloseShiftScreen> createState() => _CloseShiftScreenState();
}

class _CloseShiftScreenState extends ConsumerState<CloseShiftScreen> {
  final _counted = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;
  ShiftSummary? _result;

  @override
  void dispose() {
    _counted.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _close(String shiftId) async {
    final user = ref.read(sessionProvider).value?.user;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(shiftRepositoryProvider)
          .close(
            shiftId: shiftId,
            userId: user.id,
            countedCash: parseRupiah(_counted.text),
            note: _note.text,
          );
      ref.read(pushControllerProvider.notifier).kick();
      if (mounted) setState(() => _result = r);
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'Gagal menutup shift: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    if (result != null) {
      final diff = result.difference ?? 0;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Shift ditutup'),
          automaticallyImplyLeading: false,
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _SummaryRows(result),
            const Divider(),
            Row(
              children: [
                const Expanded(child: Text('Uang dihitung')),
                Text(
                  formatRupiah(result.countedCash ?? 0),
                  key: const Key('sum_counted'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              diff == 0
                  ? 'Pas'
                  : (diff > 0
                        ? 'Lebih ${formatRupiah(diff)}'
                        : 'Kurang ${formatRupiah(-diff)}'),
              key: const Key('sum_difference'),
              style: theme.textTheme.titleLarge?.copyWith(
                color: diff == 0
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('close_done'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: () => context.go(Routes.pos),
              child: const Text('Selesai'),
            ),
          ],
        ),
      );
    }
    final shift = ref.watch(openShiftProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Tutup shift')),
      body: shift == null
          ? const Center(child: Text('Tidak ada shift terbuka.'))
          : Builder(
              builder: (context) {
                final s = ref.watch(shiftSummaryProvider(shift.id)).value;
                final counted = parseRupiah(_counted.text);
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    24 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  children: [
                    if (s != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: _SummaryRows(s),
                        ),
                      )
                    else
                      const LinearProgressIndicator(),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('closing_cash'),
                      controller: _counted,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Uang di laci (hasil hitung)',
                        prefixText: 'Rp ',
                      ),
                    ),
                    if (s != null && _counted.text.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Selisih ${formatRupiah(counted - s.expectedCash)}',
                          key: const Key('preview_difference'),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: counted == s.expectedCash
                                ? successColor
                                : (counted < s.expectedCash
                                      ? theme.colorScheme.error
                                      : warningColor),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('closing_note'),
                      controller: _note,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                      ),
                    ),
                    if (_error != null)
                      Text(
                        _error!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('close_shift'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: _busy || _counted.text.isEmpty
                          ? null
                          : () => _close(shift.id),
                      child: const Text('Tutup shift'),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
