import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import '../home/widgets.dart';
import 'cash_chart.dart';
import 'cashflow_screen.dart';
import 'donut_chart.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';
import 'models.dart';
import 'period_bar.dart';

/// Beranda Owner: uang yang ada, pencatatan, dan ringkasan pengeluaran.
class OwnerHome extends ConsumerWidget {
  const OwnerHome({super.key, required this.session});

  final SignedIn session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(financeProvider);
    // Kembali ke Beranda = ambil angka terbaru.
    ref.listen(tabProvider, (_, tab) {
      if (tab == tabHome) {
        ref.invalidate(financeProvider);
      }
    });

    // Header digambar oleh kerangka Owner.
    return Scaffold(
      body: Backdrop(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(financeProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16 + headerRadius, 16, 16),
            children: [
              ...data.when(
                skipLoadingOnReload: true,
                loading: () => const [
                  Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (error, _) => [FinanceErrorCard(error)],
                data: (summary) => _content(context, ref, summary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    FinanceSummary summary,
  ) {
    void openCashflow() => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const CashflowScreen()));

    final cashflow = SectionCard(
      title: summary.monthly ? 'Arus kas per bulan' : 'Arus kas per hari',
      children: [CashChart(points: summary.series, monthly: summary.monthly)],
    );
    final entries = SectionCard(
      title: 'Catatan pada periode ini',
      children: [
        if (summary.entries.isEmpty)
          const Text(
            'Belum ada catatan. Buka menu, lalu pilih Setor modal atau '
            'Pengeluaran.',
            style: TextStyle(color: redup),
          ),
        for (final entry in summary.entries.take(5)) EntryRow(entry),
        if (summary.entries.length > 5)
          TextButton(onPressed: openCashflow, child: const Text('Lihat semua')),
      ],
    );
    final sales = SectionCard(
      title: 'Penjualan kasir',
      children: [
        if (summary.salesCount == 0)
          const Text(
            'Belum ada penjualan dari HP kasir pada periode ini.',
            style: TextStyle(color: redup),
          )
        else ...[
          _Line('${summary.salesCount} transaksi', summary.salesTotal),
          const Divider(height: 20),
          for (final p in summary.topProducts)
            _Line('${p.name} × ${p.quantity}', p.amount),
        ],
      ],
    );

    return [
      _Balance(summary),
      const SizedBox(height: 18),
      const PeriodBar(),
      const SizedBox(height: 12),
      _Pair(_PeriodTotals(summary), cashflow),
      const SizedBox(height: 14),
      _Pair(_ByCategory(summary), entries),
      const SizedBox(height: 14),
      sales,
    ];
  }
}

/// Berdampingan bila cukup lebar, selain itu bertumpuk.
class _Pair extends StatelessWidget {
  const _Pair(this.first, this.second);

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth >= 640
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 14),
              Expanded(child: second),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 14), second],
          ),
  );
}

class _Balance extends StatelessWidget {
  const _Balance(this.summary);

  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) => Container(
    decoration: cardDecoration(),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AccentBar(),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DotLabel('Uang usaha sekarang', color: biru),
              const SizedBox(height: 4),
              BigAmount(summary.cash + summary.bank, height: 34),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: StatTile('Kas', summary.cash, biru)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      'Bank',
                      summary.bank,
                      const Color(0xFF9B93F5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Masuk, keluar, dan selisih pada periode yang dipilih, dengan diagram donat.
class _PeriodTotals extends StatelessWidget {
  const _PeriodTotals(this.summary);

  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final moneyIn = [
      ('Penjualan kasir', summary.salesTotal, biru),
      (
        FinanceType.income.label,
        summary.total(FinanceType.income),
        const Color(0xFF9B93F5),
      ),
      (
        FinanceType.capitalIn.label,
        summary.total(FinanceType.capitalIn),
        const Color(0xFF2BB7C9),
      ),
    ];
    final moneyOut = [
      (FinanceType.expense.label, summary.total(FinanceType.expense), merah),
      (
        FinanceType.stockPurchase.label,
        summary.total(FinanceType.stockPurchase),
        const Color(0xFFE5779A),
      ),
      (
        FinanceType.ownerDraw.label,
        summary.total(FinanceType.ownerDraw),
        const Color(0xFFF2A33A),
      ),
    ];

    return SectionCard(
      title: 'Ringkasan periode',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Donut('Masuk', summary.moneyIn, moneyIn)),
            const SizedBox(width: 12),
            Expanded(child: Donut('Keluar', summary.moneyOut, moneyOut)),
          ],
        ),
        const SizedBox(height: 14),
        for (final (label, amount, color) in [...moneyIn, ...moneyOut])
          _Line(label, amount, color: color),
        const Divider(height: 20),
        _Line('Selisih', summary.moneyIn - summary.moneyOut),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.amount, {this.color});

  /// Warna bagiannya di diagram.
  final Color? color;

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        if (color != null) ...[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(label, style: const TextStyle(color: redup)),
        ),
        Text(
          rupiah(amount),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontFeatures: figures,
          ),
        ),
      ],
    ),
  );
}

/// Pengeluaran per kategori, dengan batang perbandingan.
class _ByCategory extends StatelessWidget {
  const _ByCategory(this.summary);

  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final rows = summary.byCategory;
    return SectionCard(
      title: 'Pengeluaran per kategori',
      children: [
        if (rows.isEmpty)
          const Text(
            'Belum ada pengeluaran pada periode ini.',
            style: TextStyle(color: redup),
          ),
        for (final MapEntry(:key, :value) in rows.entries) ...[
          _Line(key, value),
          LinearProgressIndicator(
            value: value / rows.values.first,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            backgroundColor: biruMuda,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
