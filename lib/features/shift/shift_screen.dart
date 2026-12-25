import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../pos/register.dart';
import '../pos/sales_sync.dart';
import 'shift_recap.dart';

class ShiftScreen extends ConsumerStatefulWidget {
  const ShiftScreen({super.key});

  @override
  ConsumerState<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends ConsumerState<ShiftScreen> {
  final _opening = TextEditingController();
  final _actual = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _opening.dispose();
    _actual.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registerProvider);
    final register = ref.read(registerProvider.notifier);
    final shift = state.shift;
    const title = sectionTitle;

    final List<Widget> content;
    if (shift == null) {
      final last = state.lastShift;
      content = [
        Panel(
          children: [
            Text('Buka shift', style: title),
            const SizedBox(height: 12),
            MoneyField(
              controller: _opening,
              label: 'Modal kas awal',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _opening.text.isEmpty
                  ? null
                  : () {
                      register.openShift(int.parse(_opening.text));
                      _opening.clear();
                    },
              child: const Text('Buka shift'),
            ),
          ],
        ),
        if (last != null)
          Panel(
            children: [
              Text(
                'Shift terakhir, ditutup pukul ${clock(last.closedAt!)}',
                style: title,
              ),
              const TearLine(),
              AmountRow('Kas yang diharapkan', last.expectedCash!),
              AmountRow('Kas aktual', last.actualCash!),
              AmountRow(
                'Selisih',
                last.actualCash! - last.expectedCash!,
                strong: true,
              ),
              if (last.note.isNotEmpty) Text('Alasan: ${last.note}'),
            ],
          ),
      ];
    } else {
      final actual = int.tryParse(_actual.text);
      final variance = actual == null ? null : actual - state.expectedCash;
      final needsNote = variance != null && variance != 0;
      final canClose =
          actual != null && (!needsNote || _note.text.trim().isNotEmpty);

      content = [
        Panel(
          children: [
            Text('Shift dibuka pukul ${clock(shift.openedAt)}', style: title),
            const TearLine(),
            for (final m in PaymentMethod.values)
              AmountRow('Penjualan ${m.label}', state.salesBy(m)),
            const TearLine(),
            AmountRow('Modal kas awal', shift.openingCash),
          ],
        ),
        Panel(
          children: [
            Text('Tutup shift', style: title),
            const SizedBox(height: 12),
            MoneyField(
              controller: _actual,
              label: 'Kas aktual di laci',
              onChanged: (_) => setState(() {}),
            ),
            if (variance != null) ...[
              const SizedBox(height: 8),
              DefaultTextStyle.merge(
                style: TextStyle(
                  color: needsNote ? Theme.of(context).colorScheme.error : null,
                ),
                child: Text(
                  needsNote
                      ? 'Selisih ${rupiah(variance)}'
                      : 'Kas sesuai, tidak ada selisih',
                ),
              ),
            ],
            if (needsNote) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Alasan selisih'),
              ),
            ],
            if (state.openBills.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Masih ada ${state.openBills.length} open bill belum dibayar.',
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: canClose
                  ? () {
                      final cash = state.salesBy(PaymentMethod.cash);
                      final other =
                          state.shiftSales.fold(
                            0,
                            (sum, s) => sum + s.totals.total,
                          ) -
                          cash;
                      register.closeShift(actual, _note.text);
                      ref
                          .read(salesSyncProvider.notifier)
                          .addShift(
                            ref.read(registerProvider).lastShift!,
                            cash: cash,
                            other: other,
                          );
                      _actual.clear();
                      _note.clear();
                    }
                  : null,
              child: const Text('Tutup shift'),
            ),
          ],
        ),
      ];
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Shift')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Rekap penjualan shift yang sedang berjalan.
              ShiftSummary(state: state),
              const SizedBox(height: 14),
              ...content,
              RecentSales(sales: state.sales.take(5).toList()),
            ],
          ),
        ),
      ),
    );
  }
}
