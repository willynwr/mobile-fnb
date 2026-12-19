import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import 'register.dart';
import 'sales_sync.dart';
import 'settings.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  PaymentMethod _method = PaymentMethod.cash;
  final _cash = TextEditingController();
  int? _paidTotal; // total dibekukan setelah dibayar

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  void _pay(int paid) {
    if (_paidTotal != null) return; // cegah dobel ketuk
    _paidTotal = ref.read(registerProvider).totals.total;
    final access = ref.read(accessProvider).value;
    final sale = ref
        .read(registerProvider.notifier)
        .pay(
          _method,
          paid,
          deviceCode: access is SignedIn ? access.device.code : 'HP01',
        );
    ref.read(salesSyncProvider.notifier).add(sale);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ReceiptScreen(sale: sale)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(registerProvider.select((s) => s.totals.total));
    final total = _paidTotal ?? current;
    final isCash = _method == PaymentMethod.cash;
    final paid = isCash ? int.tryParse(_cash.text) ?? 0 : total;
    final short = total - paid;
    final suggestions = {
      total,
      for (final note in [20000, 50000, 100000])
        if (note > total) note,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MoneyHero(label: 'Total tagihan', amount: total),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final m in PaymentMethod.values) ...[
                if (m != PaymentMethod.values.first) const SizedBox(width: 8),
                Expanded(
                  child: _MethodTile(
                    method: m,
                    selected: _method == m,
                    onTap: () => setState(() => _method = m),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (isCash) ...[
            MoneyField(
              controller: _cash,
              label: 'Uang diterima',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amount in suggestions)
                  OutlinedButton(
                    onPressed: () => setState(() => _cash.text = '$amount'),
                    child: Text(amount == total ? 'Uang pas' : rupiah(amount)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (paid >= total)
              AmountRow('Kembalian', paid - total, strong: true),
          ] else
            Text(
              'Pastikan pembayaran ${_method.label} sudah masuk '
              'sebelum menyelesaikan.',
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: payButtonStyle,
            onPressed: short > 0 ? null : () => _pay(paid),
            child: Text(
              short > 0 ? 'Kurang ${rupiah(short)}' : 'Selesaikan pembayaran',
            ),
          ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? biruMuda : putih,
      elevation: selected ? 6 : 3,
      shadowColor: bayang,
      shape: rounded(
        14,
        BorderSide(color: selected ? biru : garis, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          child: Column(
            children: [
              Icon(paymentIcon(method), color: selected ? biru : redup),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  method.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? teks : redup,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

IconData paymentIcon(PaymentMethod method) => switch (method) {
  PaymentMethod.cash => Icons.payments,
  PaymentMethod.qris => Icons.qr_code_2,
  PaymentMethod.transfer => Icons.account_balance,
  PaymentMethod.card => Icons.credit_card,
};

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        children: [
          const Icon(Icons.check_circle, color: biru, size: 56),
          const SizedBox(height: 8),
          Text(
            'Pembayaran selesai',
            textAlign: TextAlign.center,
            style: headline,
          ),
          // Kembalian paling penting bagi kasir, jadi tampil menonjol.
          if (sale.change > 0) ...[
            const SizedBox(height: 16),
            Text(
              'Kembalian',
              textAlign: TextAlign.center,
              style: sectionTitle.copyWith(color: redup),
            ),
            const SizedBox(height: 8),
            BigAmount(sale.change, height: 52, alignment: Alignment.center),
          ],
          const SizedBox(height: 20),
          Receipt(sale: sale),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          style: payButtonStyle,
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          child: const Text('Pesanan baru'),
        ),
      ),
    ),
  );
}

class Receipt extends ConsumerWidget {
  const Receipt({super.key, required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(settingsProvider).value;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: TornPaper(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (business != null && business.name.isNotEmpty) ...[
                  Text(
                    business.name,
                    textAlign: TextAlign.center,
                    style: sectionTitle,
                  ),
                  if (business.address.isNotEmpty)
                    Text(business.address, textAlign: TextAlign.center),
                  const TearLine(),
                ],
                Text(
                  sale.number,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFeatures: figures,
                  ),
                ),
                Text('Pukul ${clock(sale.time)}'),
                if (sale.label.isNotEmpty) Text(sale.label),
                const TearLine(),
                for (final l in sale.lines) ...[
                  AmountRow('${l.quantity}x ${l.item.name}', l.total),
                  if (l.options.isNotEmpty)
                    Text(
                      l.optionsLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  if (l.note.isNotEmpty)
                    Text(
                      'Catatan: ${l.note}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
                const TearLine(),
                AmountRow('Subtotal', sale.totals.subtotal),
                if (sale.totals.discount > 0)
                  AmountRow('Diskon', -sale.totals.discount),
                if (sale.totals.service > 0)
                  AmountRow('Service charge', sale.totals.service),
                if (sale.totals.tax > 0) AmountRow('Pajak', sale.totals.tax),
                AmountRow('Total', sale.totals.total, strong: true),
                AmountRow(sale.method.label, sale.paid),
                if (sale.change > 0) AmountRow('Kembalian', sale.change),
                if (business != null && business.receiptFooter.isNotEmpty) ...[
                  const TearLine(),
                  Text(business.receiptFooter, textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
