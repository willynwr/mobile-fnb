import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/api_client.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';
import 'period_bar.dart';

final _shiftsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((
  ref,
) async {
  final access = ref.watch(accessProvider).value;
  final token = access is SignedIn ? access.employee.token : null;
  final period = ref.watch(financePeriodProvider);
  if (token == null) throw const ApiFailure.network();
  final result = await ref.watch(apiClientProvider).shifts(token, period);
  return (result['data'] as List).cast<Map<String, dynamic>>();
}, retry: (_, _) => null);

/// Shift kasir yang sudah ditutup, dengan selisih kas lacinya.
class ShiftsScreen extends ConsumerWidget {
  const ShiftsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_shiftsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan shift')),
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
                error: (e, _) => [Center(child: Text(financeError(e)))],
                data: (shifts) => shifts.isEmpty
                    ? const [
                        EmptyState(
                          'Belum ada shift yang ditutup pada periode ini.',
                          icon: Icons.schedule,
                        ),
                      ]
                    : [for (final s in shifts) ..._card(s)],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _card(Map<String, dynamic> s) {
    final opened = DateTime.parse(s['opened_at'] as String);
    final closed = DateTime.parse(s['closed_at'] as String);
    final variance = (s['actual_cash'] as int) - (s['expected_cash'] as int);
    Widget line(String label, String value, [Color? color]) => Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: redup)),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontFeatures: figures,
          ),
        ),
      ],
    );

    return [
      SectionCard(
        title: '${s['cashier']}, ${dayLabel(closed)}',
        children: [
          line('Jam', '${clock(opened)} - ${clock(closed)}'),
          line('Modal kas awal', rupiah(s['opening_cash'] as int)),
          line('Penjualan tunai', rupiah(s['cash_sales'] as int)),
          line('Penjualan non-tunai', rupiah(s['other_sales'] as int)),
          line('Kas seharusnya', rupiah(s['expected_cash'] as int)),
          line('Kas di laci', rupiah(s['actual_cash'] as int)),
          line(
            'Selisih',
            variance == 0 ? 'Pas' : rupiah(variance),
            variance == 0 ? biruTua : merah,
          ),
          if ((s['notes'] as String? ?? '').isNotEmpty)
            Text('Alasan: ${s['notes']}'),
        ],
      ),
      const SizedBox(height: 12),
    ];
  }
}
