import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import 'theme.dart';

/// Garis putus-putus seperti pemisah pada struk.
class TearLine extends StatelessWidget {
  const TearLine({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: _TearPaint(),
  );
}

class _TearPaint extends StatelessWidget {
  const _TearPaint();

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 1),
    painter: _Dashes(Theme.of(context).colorScheme.outlineVariant),
  );
}

class _Dashes extends CustomPainter {
  const _Dashes(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashes oldDelegate) => oldDelegate.color != color;
}

/// Kertas struk dengan tepi sobek di atas dan bawah.
class TornPaper extends StatelessWidget {
  const TornPaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => PhysicalShape(
    clipper: const _TornClipper(),
    clipBehavior: Clip.antiAlias,
    color: putih,
    elevation: 2,
    shadowColor: bayang,
    child: Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: child,
      ),
    ),
  );
}

class _TornClipper extends CustomClipper<Path> {
  const _TornClipper();

  @override
  Path getClip(Size size) {
    const depth = 6.0;
    final teeth = (size.width / 12).round().clamp(1, 200);
    final step = size.width / teeth;
    final path = Path()..moveTo(0, depth);
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo(step * i + step / 2, 0)
        ..lineTo(step * (i + 1), depth);
    }
    path.lineTo(size.width, size.height - depth);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo(step * i - step / 2, size.height)
        ..lineTo(step * (i - 1), size.height - depth);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornClipper oldClipper) => false;
}

/// Kartu putih untuk satu kelompok isi.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.children,
    this.color = putih,
    this.borderColor = garis,
  });

  final List<Widget> children;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: color,
      shape: rounded(14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

/// Nilai uang berukuran besar; mengecil sendiri kalau tidak muat.
class BigAmount extends StatelessWidget {
  const BigAmount(
    this.amount, {
    super.key,
    this.height = 48,
    this.alignment = Alignment.centerLeft,
  });

  final int amount;
  final double height;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        rupiah(amount),
        style: TextStyle(
          fontSize: height * 0.75,
          height: 1.1,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
          color: biruTua,
          fontFeatures: figures,
        ),
      ),
    ),
  );
}

/// Angka terpenting di layar.
class MoneyHero extends StatelessWidget {
  const MoneyHero({super.key, required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Panel(
    color: biruMuda,
    children: [
      Text(
        label,
        style: const TextStyle(color: redup, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 6),
      BigAmount(amount),
    ],
  );
}

/// Dulu garis warna di puncak kartu; gaya iOS tidak memakainya.
class AccentBar extends StatelessWidget {
  const AccentBar({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Latar layar: abu muda polos.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(color: latar, child: child);
}

class AmountRow extends StatelessWidget {
  const AmountRow(this.label, this.amount, {super.key, this.strong = false});

  final String label;
  final int amount;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: strong ? 22 : 14,
      fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
      letterSpacing: strong ? -0.4 : 0,
      color: strong ? colors.onSurface : colors.onSurfaceVariant,
      fontFeatures: figures,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(rupiah(amount), style: style.copyWith(color: colors.onSurface)),
        ],
      ),
    );
  }
}

class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    keyboardType: TextInputType.number,
    style: const TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      fontFeatures: figures,
    ),
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(12),
    ],
    decoration: InputDecoration(labelText: label, prefixText: 'Rp '),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.icon = Icons.receipt_long});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Material(
            color: biruMuda,
            shape: const CircleBorder(),
            child: SizedBox.square(
              dimension: 76,
              child: Icon(icon, size: 34, color: biru),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
