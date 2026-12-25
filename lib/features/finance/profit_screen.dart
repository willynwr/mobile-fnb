import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import 'export_button.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';
import 'models.dart';
import 'period_bar.dart';
import 'report.dart';

/// Laba rugi sederhana pada periode yang dipilih.
class ProfitScreen extends ConsumerWidget {
  const ProfitScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(financeProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laba rugi'),
        actions: [
          ExportButton(
            (api, token, period) async =>
                profitReport(await api.financeExport(token, period), period),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const PeriodBar(),
              const SizedBox(height: 12),
              ...data.when(
                skipLoadingOnReload: true,
                loading: () => const [
                  Center(child: CircularProgressIndicator()),
                ],
                error: (error, _) => [FinanceErrorCard(error)],
                data: _report,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _report(FinanceSummary s) {
    final expense = s.total(FinanceType.expense);
    final gross = s.salesNet - s.productCost;
    return [
      SectionCard(
        title: 'Pendapatan',
        children: [
          _Row('Penjualan kasir (tanpa pajak)', s.salesNet),
          _Row('Pemasukan lain', s.total(FinanceType.income)),
          const Divider(height: 20),
          _Row('Total pendapatan', s.revenue, strong: true),
        ],
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: 'Harga pokok',
        children: [
          _Row('HPP produk terjual', s.cogs),
          _Row('Bahan terbuang dan selisih stok', s.stockLoss),
          const Divider(height: 20),
          _Row('Laba kotor', s.revenue - s.cogs - s.stockLoss, strong: true),
        ],
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: 'Pengeluaran',
        children: [
          for (final MapEntry(:key, :value) in s.byCategory.entries)
            _Row(key, value),
          if (s.byCategory.isEmpty)
            const Text(
              'Belum ada pengeluaran.',
              style: TextStyle(color: redup),
            ),
          const Divider(height: 20),
          _Row('Total pengeluaran', expense, strong: true),
        ],
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: s.profit < 0 ? 'Rugi' : 'Laba',
        children: [
          Text(
            rupiah(s.profit),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: s.profit < 0 ? merah : biruTua,
              fontFeatures: figures,
            ),
          ),
          const Text(
            'Setor modal, tarik pribadi, dan pajak tidak dihitung.',
            style: TextStyle(color: redup, fontSize: 13),
          ),
        ],
      ),
      if (s.productCost > 0) ...[
        const SizedBox(height: 14),
        SectionCard(
          title: 'Margin produk kasir',
          children: [
            _Row('Penjualan', s.salesNet),
            _Row('Harga modal produk terjual', s.productCost),
            _Row('Margin', gross, strong: true),
            const Text(
              'Termasuk harga modal manual. Yang mengurangi laba hanya HPP '
              'produk beresep.',
              style: TextStyle(color: redup, fontSize: 13),
            ),
          ],
        ),
      ],
    ];
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.amount, {this.strong = false});

  final String label;
  final int amount;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: strong ? teks : redup)),
        ),
        Text(
          rupiah(amount),
          style: TextStyle(
            fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            fontFeatures: figures,
          ),
        ),
      ],
    ),
  );
}
