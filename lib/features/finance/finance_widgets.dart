import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import 'finance_controller.dart';
import 'models.dart';

class FinanceErrorCard extends ConsumerWidget {
  const FinanceErrorCard(this.error, {super.key});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Panel(
    children: [
      Text(financeError(error), textAlign: TextAlign.center),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => ref.invalidate(financeProvider),
        child: const Text('Coba lagi'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () {
          // Tutup layar di atas Beranda dulu, supaya layar PIN terlihat.
          Navigator.of(context).popUntil((route) => route.isFirst);
          ref.read(accessProvider.notifier).lock();
        },
        child: const Text('Kunci dan masuk lagi'),
      ),
    ],
  );
}

/// Satu catatan. Uang masuk biru, uang keluar merah.
class EntryRow extends StatelessWidget {
  const EntryRow(this.entry, {super.key, this.onDelete});

  final FinanceEntry entry;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final direction = entry.type.direction;
    final color = switch (direction) {
      1 => biru,
      -1 => merah,
      _ => redup,
    };
    final sign = switch (direction) {
      1 => '+',
      -1 => '-',
      _ => '',
    };
    final account = entry.type == FinanceType.transfer
        ? 'dari ${entry.account.label}'
        : entry.account.label;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.description,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${entry.category ?? entry.type.label}, $account, '
                  '${dayLabel(entry.date)}',
                  style: const TextStyle(color: redup, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$sign${rupiah(entry.amount)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: figures,
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Hapus',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
        ],
      ),
    );
  }
}

/// Kartu dashboard berjudul.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: cardDecoration(),
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: sectionTitle),
        const SizedBox(height: 10),
        ...children,
      ],
    ),
  );
}
