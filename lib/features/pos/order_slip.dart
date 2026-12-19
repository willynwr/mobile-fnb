import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import 'modifier_sheet.dart';
import 'models.dart';
import 'payment_screen.dart';
import 'register.dart';
import 'settings.dart';

/// Pesanan aktif di layar penuh (HP).
class OrderPage extends StatelessWidget {
  const OrderPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pesanan')),
    body: const SafeArea(child: OrderSlip()),
  );
}

/// Pesanan aktif, disusun seperti struk yang akan dicetak.
class OrderSlip extends ConsumerWidget {
  const OrderSlip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registerProvider);
    final register = ref.read(registerProvider.notifier);
    final totals = state.totals;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Material(
        color: putih,
        elevation: 0,
        shadowColor: bayang,
        shape: rounded(22, const BorderSide(color: garis)),
        clipBehavior: Clip.antiAlias,
        child: state.lines.isEmpty
            ? const EmptyState('Belum ada item. Pilih menu untuk mulai.')
            : Material(
                type: MaterialType.transparency,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final header = Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              state.billLabel.isEmpty
                                  ? 'Pesanan baru'
                                  : state.billLabel,
                              style: sectionTitle,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _hold(context, ref),
                            icon: const Icon(Icons.pause),
                            label: const Text('Tahan'),
                          ),
                        ],
                      ),
                    );
                    Widget lineTile(BuildContext context, int i) {
                      final l = state.lines[i];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: () async {
                              final edited = await showModifierSheet(
                                context,
                                l.item,
                                existing: l,
                              );
                              if (edited != null) {
                                register.addLine(edited, replacing: i);
                              }
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (l.options.isNotEmpty) Text(l.optionsLabel),
                                if (l.note.isNotEmpty)
                                  Text('Catatan: ${l.note}'),
                                Text(
                                  'Ketuk untuk ubah',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                tooltip: l.quantity == 1 ? 'Hapus' : 'Kurangi',
                                onPressed: () =>
                                    register.setQuantity(i, l.quantity - 1),
                                icon: Icon(
                                  l.quantity == 1
                                      ? Icons.delete_outline
                                      : Icons.remove,
                                ),
                              ),
                              Text(
                                '${l.quantity}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontFeatures: figures,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tambah',
                                onPressed: () =>
                                    register.setQuantity(i, l.quantity + 1),
                                icon: const Icon(Icons.add),
                              ),
                              const Spacer(),
                              Text(
                                rupiah(l.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: figures,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    }

                    final footer = Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TearLine(),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final d
                                  in ref
                                          .watch(settingsProvider)
                                          .value
                                          ?.discounts ??
                                      const <DiscountPreset>[])
                                FilterChip(
                                  label: Text(
                                    '${d.name} ${percent(d.rateBps)}',
                                  ),
                                  selected: state.discount?.id == d.id,
                                  onSelected: (on) =>
                                      register.setDiscount(on ? d : null),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          AmountRow('Subtotal', totals.subtotal),
                          if (totals.discount > 0)
                            AmountRow('Diskon', -totals.discount),
                          if (totals.service > 0)
                            AmountRow('Service charge', totals.service),
                          if (totals.tax > 0)
                            AmountRow(
                              totals.taxInclusive
                                  ? 'Termasuk pajak'
                                  : 'Pajak ${percent(state.config.taxBps)}',
                              totals.tax,
                            ),
                          const TearLine(),
                          const Text(
                            'Total',
                            style: TextStyle(
                              color: redup,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          BigAmount(
                            totals.total,
                            height: 42,
                            alignment: Alignment.centerRight,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            style: payButtonStyle,
                            onPressed: state.shift == null
                                ? () {
                                    ref
                                        .read(tabProvider.notifier)
                                        .select(tabShift);
                                    Navigator.of(context)
                                        .popUntil((r) => r.isFirst);
                                  }
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const PaymentScreen(),
                                    ),
                                  ),
                            child: Text(
                              state.shift == null
                                  ? 'Buka shift untuk bayar'
                                  : 'Bayar',
                            ),
                          ),
                        ],
                      ),
                    );

                    // Layar pendek (HP mendatar): semuanya ikut digulir.
                    if (constraints.maxHeight < 560) {
                      return ListView(
                        children: [
                          header,
                          for (var i = 0; i < state.lines.length; i++) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: lineTile(context, i),
                            ),
                            if (i < state.lines.length - 1) const TearLine(),
                          ],
                          footer,
                        ],
                      );
                    }
                    return Column(
                      children: [
                        header,
                        Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: state.lines.length,
                            separatorBuilder: (_, _) => const TearLine(),
                            itemBuilder: lineTile,
                          ),
                        ),
                        footer,
                      ],
                    );
                  },
                ),
              ),
      ),
    );
  }

  Future<void> _hold(BuildContext context, WidgetRef ref) async {
    final current = ref.read(registerProvider).billLabel;
    final label = await showDialog<String>(
      context: context,
      builder: (_) => _HoldDialog(initial: current),
    );
    if (label == null) return;
    ref.read(registerProvider.notifier).holdBill(label);
    // Di HP, tutup layar pesanan setelah ditahan.
    if (context.mounted &&
        context.findAncestorWidgetOfExactType<OrderPage>() != null) {
      Navigator.of(context).pop();
    }
  }
}

class _HoldDialog extends StatefulWidget {
  const _HoldDialog({required this.initial});

  final String initial;

  @override
  State<_HoldDialog> createState() => _HoldDialogState();
}

class _HoldDialogState extends State<_HoldDialog> {
  late final _label = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Tahan pesanan'),
    content: TextField(
      controller: _label,
      autofocus: true,
      maxLength: 30,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'Nama atau nomor meja'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _label.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, _label.text.trim()),
        child: const Text('Tahan'),
      ),
    ],
  );
}

Future<void> showOpenBills(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => ListView(
        shrinkWrap: true,
        children: [
          for (final bill in ref.read(registerProvider).openBills)
            ListTile(
              title: Text(bill.label),
              subtitle: Text(
                bill.lines
                    .map((l) => '${l.quantity}x ${l.item.name}')
                    .join(', '),
              ),
              trailing: const Text('Lanjutkan'),
              onTap: () {
                final resumed = ref
                    .read(registerProvider.notifier)
                    .resumeBill(bill);
                Navigator.pop(sheet);
                if (!resumed) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Tahan atau selesaikan pesanan aktif lebih dulu.',
                      ),
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
