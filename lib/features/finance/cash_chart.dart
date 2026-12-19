import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import 'models.dart';

/// Batas atas sumbu yang bulat: 1, 2, 2,5, atau 5 kali pangkat sepuluh.
double axisTop(int largest) {
  final magnitude = pow(10, (log(largest) / ln10).floor()).toDouble();
  return [
    1,
    2,
    2.5,
    5,
    10,
  ].map((step) => step * magnitude).firstWhere((top) => top >= largest);
}

/// Garis uang masuk dan keluar per hari atau per bulan. Ketuk untuk angkanya.
class CashChart extends StatefulWidget {
  const CashChart({super.key, required this.points, required this.monthly});

  final List<CashPoint> points;
  final bool monthly;

  @override
  State<CashChart> createState() => _CashChartState();
}

class _CashChartState extends State<CashChart> {
  static const _height = 150.0;
  static const _axisWidth = 46.0;

  int? _selected;

  @override
  void didUpdateWidget(CashChart old) {
    super.didUpdateWidget(old);
    if (old.points != widget.points) _selected = null;
  }

  String _name(CashPoint p) => widget.monthly
      ? '${longMonths[p.date.month - 1]} ${p.date.year}'
      : dayLabel(p.date);

  String _tick(CashPoint p) {
    if (!widget.monthly) return '${p.date.day}';
    final first = widget.points.first.date.year;
    final month = shortMonths[p.date.month - 1];
    return widget.points.last.date.year == first
        ? month
        : "$month '${p.date.year % 100}";
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final largest = points.fold(
      0,
      (m, p) => max(m, max(p.moneyIn, p.moneyOut)),
    );
    if (largest == 0) {
      return const Text(
        'Belum ada uang masuk atau keluar pada periode ini.',
        style: TextStyle(color: redup),
      );
    }
    final top = axisTop(largest);
    final chosen =
        _selected ??
        points.lastIndexWhere((p) => p.moneyIn > 0 || p.moneyOut > 0);
    final point = points[chosen];
    const axisStyle = TextStyle(color: redup, fontSize: 11);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [_Key(biru, 'Uang masuk'), _Key(merah, 'Uang keluar')],
        ),
        const SizedBox(height: 8),
        Text(
          '${_name(point)}: masuk ${rupiah(point.moneyIn)}, '
          'keluar ${rupiah(point.moneyOut)}',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final slot = (constraints.maxWidth - _axisWidth) / points.length;
            final every = max(1, (points.length / 6).ceil());

            return Column(
              children: [
                SizedBox(
                  height: _height + 8,
                  child: Stack(
                    children: [
                      for (final share in const [1.0, 0.5, 0.0]) ...[
                        Positioned(
                          left: _axisWidth,
                          right: 0,
                          bottom: _height * share,
                          child: const SizedBox(
                            height: 1,
                            child: ColoredBox(color: garis),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          bottom: max(0, _height * share - 7),
                          child: Text(
                            shortAmount(top * share),
                            style: axisStyle,
                          ),
                        ),
                      ],
                      Positioned(
                        left: _axisWidth,
                        right: 0,
                        bottom: 0,
                        height: _height,
                        child: CustomPaint(
                          painter: _LinePainter(points, top, chosen),
                        ),
                      ),
                      // Daerah ketuk per hari atau bulan, di atas garis.
                      Positioned(
                        left: _axisWidth,
                        right: 0,
                        bottom: 0,
                        height: _height,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < points.length; i++)
                              Expanded(
                                child: MouseRegion(
                                  onEnter: (_) => setState(() => _selected = i),
                                  child: GestureDetector(
                                    key: ValueKey('chart-$i'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setState(() => _selected = i),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 16,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var i = 0; i < points.length; i += every)
                        Positioned(
                          left: _axisWidth + slot * (i + 0.5) - 24,
                          width: 48,
                          child: Text(
                            _tick(points[i]),
                            textAlign: TextAlign.center,
                            style: axisStyle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.points, this.top, this.chosen);

  final List<CashPoint> points;
  final double top;
  final int chosen;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / points.length;
    Offset at(int i, int value) =>
        Offset(slot * (i + 0.5), size.height * (1 - value / top));

    canvas.drawLine(
      Offset(slot * (chosen + 0.5), 0),
      Offset(slot * (chosen + 0.5), size.height),
      Paint()
        ..color = redup.withValues(alpha: 0.4)
        ..strokeWidth = 1,
    );

    for (final (color, value) in [
      (biru, (CashPoint p) => p.moneyIn),
      (merah, (CashPoint p) => p.moneyOut),
    ]) {
      var last = at(0, value(points.first));
      final line = Path()..moveTo(last.dx, last.dy);
      for (var i = 1; i < points.length; i++) {
        final next = at(i, value(points[i]));
        // Titik kendali sejajar mendatar: melengkung tanpa turun di bawah nol.
        final middle = (last.dx + next.dx) / 2;
        line.cubicTo(middle, last.dy, middle, next.dy, next.dx, next.dy);
        last = next;
      }
      final area = Path.from(line)
        ..lineTo(last.dx, size.height)
        ..lineTo(slot * 0.5, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      final dot = at(chosen, value(points[chosen]));
      canvas.drawCircle(dot, 6, Paint()..color = putih);
      canvas.drawCircle(dot, 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.points != points || old.top != top || old.chosen != chosen;
}

class _Key extends StatelessWidget {
  const _Key(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: redup, fontSize: 13)),
    ],
  );
}
