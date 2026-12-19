import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import 'finance_controller.dart';
import 'models.dart';

/// Tahun terlama yang bisa dipilih.
const _yearsBack = 5;

/// Memilih periode: rentang tanggal, satu bulan, atau satu tahun.
class PeriodBar extends ConsumerWidget {
  const PeriodBar({super.key});

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    PeriodMode mode,
  ) async {
    final current = ref.read(financePeriodProvider);
    final today = DateUtils.dateOnly(DateTime.now());
    final from = current.from.isAfter(today) ? today : current.from;

    final FinancePeriod? picked;
    switch (mode) {
      case PeriodMode.range:
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(today.year - _yearsBack),
          lastDate: today,
          initialDateRange: DateTimeRange(
            start: from,
            end: current.to.isAfter(today) ? today : current.to,
          ),
          helpText: 'Pilih rentang tanggal',
          cancelText: 'Batal',
          confirmText: 'Pakai',
          saveText: 'Pakai',
        );
        picked = range == null
            ? null
            : FinancePeriod.range(range.start, range.end);
      case PeriodMode.month:
        picked = await showDialog<FinancePeriod>(
          context: context,
          builder: (_) => _MonthDialog(initial: from),
        );
      case PeriodMode.year:
        picked = await showDialog<FinancePeriod>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Pilih tahun'),
            children: [
              for (var y = today.year; y >= today.year - _yearsBack; y--)
                SimpleDialogOption(
                  onPressed: () =>
                      Navigator.pop(context, FinancePeriod.year(y)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('$y', style: sectionTitle),
                  ),
                ),
            ],
          ),
        );
    }
    if (picked != null) {
      ref.read(financePeriodProvider.notifier).select(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(financePeriodProvider);
    final select = ref.read(financePeriodProvider.notifier).select;
    final next = period.shift(1);
    final hasNext = !next.from.isAfter(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final mode in PeriodMode.values)
              ChoiceChip(
                label: Text(mode.label),
                selected: period.mode == mode,
                showCheckmark: false,
                onSelected: (_) => _pick(context, ref, mode),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              tooltip: 'Sebelumnya',
              onPressed: () => select(period.shift(-1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pick(context, ref, period.mode),
                icon: const Icon(Icons.event, size: 18),
                label: Text(period.label, textAlign: TextAlign.center),
              ),
            ),
            IconButton(
              tooltip: 'Berikutnya',
              onPressed: hasNext ? () => select(next) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}

class _MonthDialog extends StatefulWidget {
  const _MonthDialog({required this.initial});

  final DateTime initial;

  @override
  State<_MonthDialog> createState() => _MonthDialogState();
}

class _MonthDialogState extends State<_MonthDialog> {
  late int _year = widget.initial.year;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    return AlertDialog(
      title: const Text('Pilih bulan'),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Tahun sebelumnya',
                  onPressed: _year > today.year - _yearsBack
                      ? () => setState(() => _year--)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: sectionTitle,
                  ),
                ),
                IconButton(
                  tooltip: 'Tahun berikutnya',
                  onPressed: _year < today.year
                      ? () => setState(() => _year++)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var m = 1; m <= 12; m++)
                  ChoiceChip(
                    label: SizedBox(
                      width: 34,
                      child: Text(
                        shortMonths[m - 1],
                        textAlign: TextAlign.center,
                      ),
                    ),
                    selected:
                        _year == widget.initial.year &&
                        m == widget.initial.month,
                    showCheckmark: false,
                    onSelected: DateTime(_year, m).isAfter(today)
                        ? null
                        : (_) => Navigator.pop(
                            context,
                            FinancePeriod.month(_year, m),
                          ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}
