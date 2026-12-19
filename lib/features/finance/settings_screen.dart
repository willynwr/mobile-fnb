import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../access/access_controller.dart';
import '../pos/settings.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';

String? _token(WidgetRef ref) {
  final state = ref.read(accessProvider).value;
  return state is SignedIn ? state.employee.token : null;
}

/// Pengaturan usaha: isi struk, pajak, service charge, dan diskon.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

/// Satu baris diskon yang sedang diisi.
class _Discount {
  _Discount(this.id, String name, String rate)
    : name = TextEditingController(text: name),
      rate = TextEditingController(text: rate);

  final String id;
  final TextEditingController name;
  final TextEditingController rate;
}

String _plain(int bps) => percent(bps).replaceAll('%', '');

/// "10" atau "7,5" persen menjadi basis poin.
int? _bps(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value == null ? null : (value * 100).round();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _footer = TextEditingController();
  final _tax = TextEditingController();
  final _service = TextEditingController();
  final List<_Discount> _discounts = [];
  bool _inclusive = false;
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = _token(ref);
    try {
      if (token == null) throw const ApiFailure.network();
      final json = await ref.read(apiClientProvider).settings(token);
      final s = BusinessSettings.fromJson(json);
      if (!mounted) return;
      setState(() {
        _name.text = s.name;
        _address.text = s.address;
        _footer.text = s.receiptFooter;
        _tax.text = _plain(s.price.taxBps);
        _service.text = _plain(s.price.serviceBps);
        _inclusive = s.price.taxInclusive;
        _discounts.addAll([
          for (final d in s.discounts)
            _Discount(d.id, d.name, _plain(d.rateBps)),
        ]);
        _loaded = true;
      });
    } on ApiFailure catch (e) {
      if (mounted) setState(() => _error = financeError(e));
    }
  }

  Future<void> _save() async {
    final tax = _bps(_tax.text);
    final service = _bps(_service.text);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Isi nama usaha.');
      return;
    }
    if (tax == null || service == null) {
      setState(
        () => _error = 'Pajak dan service diisi angka, 0 bila tidak ada.',
      );
      return;
    }
    final discounts = <Map<String, dynamic>>[];
    for (final d in _discounts) {
      final rate = _bps(d.rate.text);
      if (d.name.text.trim().isEmpty || rate == null || rate <= 0) {
        setState(() => _error = 'Lengkapi nama dan persen tiap diskon.');
        return;
      }
      discounts.add({'id': d.id, 'name': d.name.text.trim(), 'rate_bps': rate});
    }
    final token = _token(ref);
    if (token == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).saveSettings(token, {
        'name': _name.text.trim(),
        'address': _address.text.trim(),
        'receipt_footer': _footer.text.trim(),
        'tax_bps': tax,
        'tax_inclusive': _inclusive,
        'service_bps': service,
        'discounts': discounts,
      });
      ref.invalidate(settingsProvider);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pengaturan disimpan')));
    } on ApiFailure catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = financeError(e);
        });
      }
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool number = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pengaturan usaha')),
    body: !_loaded
        ? Center(
            child: _error == null
                ? const CircularProgressIndicator()
                : Text(_error!),
          )
        : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionCard(
                      title: 'Struk',
                      children: [
                        _field(_name, 'Nama usaha'),
                        _field(_address, 'Alamat'),
                        _field(_footer, 'Pesan di bawah struk'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: 'Pajak dan service',
                      children: [
                        _field(_tax, 'Pajak (%)', number: true),
                        Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Harga sudah termasuk pajak'),
                            value: _inclusive,
                            onChanged: (v) => setState(() => _inclusive = v),
                          ),
                        ),
                        _field(_service, 'Service charge (%)', number: true),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: 'Diskon di kasir',
                      children: [
                        for (final d in _discounts)
                          Row(
                            children: [
                              Expanded(flex: 3, child: _field(d.name, 'Nama')),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: _field(d.rate, 'Persen', number: true),
                              ),
                              IconButton(
                                tooltip: 'Hapus diskon',
                                onPressed: () =>
                                    setState(() => _discounts.remove(d)),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        if (_discounts.length < 10)
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _discounts.add(
                                _Discount(newRequestId(), '', ''),
                              ),
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah diskon'),
                          ),
                      ],
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: merah),
                        ),
                      ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: const Text('Simpan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
  );
}
