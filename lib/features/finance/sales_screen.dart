import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/api_client.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import '../pos/register.dart';
import 'export_button.dart';
import 'finance_controller.dart';
import 'period_bar.dart';
import 'report.dart';

final _salesProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final access = ref.watch(accessProvider).value;
  final token = access is SignedIn ? access.employee.token : null;
  final period = ref.watch(financePeriodProvider);
  if (token == null) throw const ApiFailure.network();
  return ref.watch(apiClientProvider).sales(token, period);
}, retry: (_, _) => null);

String _method(String code) => PaymentMethod.values.byName(code).label;

String _when(String iso) {
  final time = DateTime.parse(iso);
  return '${dayLabel(time)}, ${clock(time)}';
}

/// Riwayat penjualan kasir: lihat rincian dan batalkan yang salah.
class SalesScreen extends ConsumerWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_salesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Penjualan'),
        actions: [
          ExportButton((api, token, period) async {
            final result = await api.salesExport(token, period);
            return salesReport(
              (result['data'] as List).cast<Map<String, dynamic>>(),
              period,
            );
          }),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: PeriodBar(),
              ),
              Expanded(
                child: data.when(
                  skipLoadingOnReload: true,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text(financeError(e))),
                  data: (result) => _list(context, ref, result),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> result,
  ) {
    final sales = (result['data'] as List).cast<Map<String, dynamic>>();
    final count = result['count'] as int;
    if (sales.isEmpty) {
      return const EmptyState(
        'Belum ada penjualan kasir pada periode ini.',
        icon: Icons.receipt_long_outlined,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (count > sales.length)
          Text(
            'Menampilkan ${sales.length} terbaru dari $count.',
            style: const TextStyle(color: redup, fontSize: 13),
          ),
        for (final sale in sales)
          Card(
            child: ListTile(
              title: Text(_when(sale['time'] as String)),
              subtitle: Text(
                [
                  sale['cashier'] as String,
                  _method(sale['method'] as String),
                  if (sale['cancelled'] == true) 'DIBATALKAN',
                ].join(' · '),
                style: TextStyle(
                  color: sale['cancelled'] == true ? merah : redup,
                ),
              ),
              trailing: Text(
                rupiah(sale['total'] as int),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontFeatures: figures,
                  decoration: sale['cancelled'] == true
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => _SaleDetail(sale: sale, parent: ref),
              ),
            ),
          ),
      ],
    );
  }
}

class _SaleDetail extends StatefulWidget {
  const _SaleDetail({required this.sale, required this.parent});

  final Map<String, dynamic> sale;
  final WidgetRef parent;

  @override
  State<_SaleDetail> createState() => _SaleDetailState();
}

class _SaleDetailState extends State<_SaleDetail> {
  final _reason = TextEditingController();
  bool _asking = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _cancel() async {
    final ref = widget.parent;
    final access = ref.read(accessProvider).value;
    final token = access is SignedIn ? access.employee.token : null;
    if (token == null) return;
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = 'Isi alasan pembatalan.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(apiClientProvider)
          .cancelSale(token, widget.sale['id'] as String, _reason.text.trim());
      ref.invalidate(_salesProvider);
      ref.invalidate(financeProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = financeError(e);
        });
      }
    }
  }

  Widget _line(String label, int amount) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 8),
      Text(rupiah(amount), style: const TextStyle(fontFeatures: figures)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    final cancelled = sale['cancelled'] == true;
    return AlertDialog(
      title: Text(sale['number'] as String),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${_when(sale['time'] as String)} · ${sale['cashier']} · '
            '${_method(sale['method'] as String)}',
            style: const TextStyle(color: redup, fontSize: 13),
          ),
          const SizedBox(height: 10),
          for (final l in (sale['lines'] as List).cast<Map<String, dynamic>>())
            _line(
              '${l['quantity']} × ${l['name']}'
              '${l['options'] == null ? '' : ' (${l['options']})'}',
              (l['quantity'] as int) * (l['unit_price'] as int),
            ),
          const Divider(),
          if (sale['discount'] as int > 0)
            _line('Diskon', -(sale['discount'] as int)),
          if (sale['service'] as int > 0)
            _line('Service', sale['service'] as int),
          if (sale['tax'] as int > 0) _line('Pajak', sale['tax'] as int),
          _line('Total', sale['total'] as int),
          if (cancelled)
            Text(
              'Dibatalkan: ${sale['cancel_reason']}',
              style: const TextStyle(color: merah),
            ),
          if (_asking) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _reason,
              decoration: const InputDecoration(labelText: 'Alasan batal'),
            ),
            const Text(
              'Uangnya dikeluarkan lagi dari pembukuan.',
              style: TextStyle(color: redup, fontSize: 13),
            ),
          ],
          if (_error != null)
            Text(_error!, style: const TextStyle(color: merah)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
        if (!cancelled)
          TextButton(
            onPressed: _busy
                ? null
                : _asking
                ? _cancel
                : () => setState(() => _asking = true),
            style: TextButton.styleFrom(foregroundColor: merah),
            child: Text(_asking ? 'Ya, batalkan' : 'Batalkan penjualan'),
          ),
      ],
    );
  }
}
