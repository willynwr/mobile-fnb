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
    child: CustomPaint(size: Size(double.infinity, 1), painter: _Dashes()),
  );
}

class _Dashes extends CustomPainter {
  const _Dashes();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = line
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashes oldDelegate) => false;
}

/// Kertas struk dengan tepi sobek di atas dan bawah.
class TornPaper extends StatelessWidget {
  const TornPaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _TornClipper(),
    child: Material(
      color: paper,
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

/// Wadah putih membulat untuk satu kelompok isi.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.children, this.color = paper});

  final List<Widget> children;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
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

/// Angka besar di atas latar pandan.
class MoneyHero extends StatelessWidget {
  const MoneyHero({super.key, required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Panel(
    color: pandan,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: Color(0xFFCFE3D8),
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          rupiah(amount),
          style: const TextStyle(
            fontSize: 42,
            height: 1.1,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: paper,
            fontFeatures: figures,
          ),
        ),
      ),
    ],
  );
}

class AmountRow extends StatelessWidget {
  const AmountRow(this.label, this.amount, {super.key, this.strong = false});

  final String label;
  final int amount;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: strong ? 22 : 14,
      fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
      letterSpacing: strong ? -0.4 : 0,
      color: strong ? ink : muted,
      fontFeatures: figures,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(rupiah(amount), style: style.copyWith(color: ink)),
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
          CircleAvatar(
            radius: 36,
            backgroundColor: const Color(0xFFD8EBE0),
            foregroundColor: pandan,
            child: Icon(icon, size: 34),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}
