import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import 'finance_controller.dart';
import 'finance_widgets.dart';
import 'models.dart';

/// "5 menit lalu", "3 jam lalu", atau tanggalnya.
String timeAgo(DateTime time, {DateTime? now}) {
  final passed = (now ?? DateTime.now()).difference(time);
  if (passed.inMinutes < 1) return 'baru saja';
  if (passed.inHours < 1) return '${passed.inMinutes} menit lalu';
  if (passed.inDays < 1) return '${passed.inHours} jam lalu';
  return '${dayLabel(time)}, ${clock(time)}';
}

/// Tim dan HP kasir. Kosong bila tidak punya izin.
class MonitorSection extends ConsumerWidget {
  const MonitorSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Monitor? monitor = ref.watch(monitorProvider).value;
    if (monitor == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Tim',
          children: [
            for (final e in monitor.employees)
              _Row(
                e.name,
                e.role,
                e.lastLogin == null
                    ? 'Belum pernah masuk'
                    : 'Masuk ${timeAgo(e.lastLogin!)}',
              ),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: 'HP kasir',
          children: [
            if (monitor.devices.isEmpty) const Text('Belum ada HP terdaftar.'),
            for (final d in monitor.devices)
              _Row(
                d.name,
                d.code,
                d.lastSeen == null
                    ? 'Belum dipakai'
                    : 'Aktif ${timeAgo(d.lastSeen!)}',
              ),
          ],
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.title, this.subtitle, this.trailing);

  final String title;
  final String subtitle;
  final String trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                subtitle,
                style: const TextStyle(color: redup, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: Text(
            trailing,
            textAlign: TextAlign.end,
            style: const TextStyle(color: redup, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}
