import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';

/// Diagram donat dengan total di tengah: porsi tiap bagian dari total.
class Donut extends StatelessWidget {
  const Donut(this.title, this.total, this.parts, {super.key});

  final String title;
  final int total;
  final List<(String, int, Color)> parts;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$title ${rupiah(total)}',
    child: Center(
      child: SizedBox.square(
        dimension: 132,
        child: CustomPaint(
          painter: _DonutPainter([
            for (final (_, amount, color) in parts)
              if (amount > 0) (amount, color),
          ]),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(color: redup, fontSize: 12)),
                Text(
                  shortAmount(total.toDouble()),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFeatures: figures,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.parts);

  final List<(int, Color)> parts;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 16.0;
    final box = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final total = parts.fold(0, (sum, p) => sum + p.$1);
    if (total == 0) {
      canvas.drawArc(box, 0, 2 * pi, false, paint..color = garis);
      return;
    }
    // Celah kecil antar bagian supaya batasnya terbaca.
    final gap = parts.length > 1 ? 0.04 : 0.0;
    var start = -pi / 2;
    for (final (amount, color) in parts) {
      final sweep = 2 * pi * amount / total;
      canvas.drawArc(
        box,
        start + gap / 2,
        max(0.01, sweep - gap),
        false,
        paint..color = color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}
