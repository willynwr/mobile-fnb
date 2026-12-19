import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/api_client.dart';
import '../access/access_controller.dart';
import 'export_button.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';
import 'models.dart';
import 'period_bar.dart';
import 'report.dart';

/// Semua uang masuk dan keluar pada satu periode.
class CashflowScreen extends ConsumerWidget {
  const CashflowScreen({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    FinanceEntry entry,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus catatan ini?'),
        content: Text(
          '${entry.description}. Saldo dikembalikan seperti sebelum dicatat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    final state = ref.read(accessProvider).value;
    final token = state is SignedIn ? state.employee.token : null;
    if (ok != true || token == null) return;
    try {
      await ref.read(apiClientProvider).cancelFinanceEntry(token, entry.id);
      ref.invalidate(financeProvider);
    } on ApiFailure catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(financeError(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(financeProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Arus kas'),
        actions: [
          ExportButton(
            (api, token, period) async =>
                cashflowReport(await api.financeExport(token, period), period),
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
                data: (summary) => [
                  Panel(
                    children: [
                      AmountRow('Uang masuk', summary.moneyIn),
                      AmountRow('Uang keluar', summary.moneyOut),
                      const TearLine(),
                      AmountRow(
                        'Selisih',
                        summary.moneyIn - summary.moneyOut,
                        strong: true,
                      ),
                    ],
                  ),
                  Panel(
                    children: [
                      if (summary.entries.isEmpty)
                        const Text(
                          'Belum ada catatan pada periode ini.',
                          style: TextStyle(color: redup),
                        ),
                      if (summary.entryCount > summary.entries.length)
                        Text(
                          'Menampilkan ${summary.entries.length} catatan '
                          'terbaru dari ${summary.entryCount}. Pilih periode '
                          'lebih pendek untuk melihat sisanya.',
                          style: const TextStyle(color: redup, fontSize: 13),
                        ),
                      for (final entry in summary.entries)
                        EntryRow(
                          entry,
                          onDelete: () => _delete(context, ref, entry),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
