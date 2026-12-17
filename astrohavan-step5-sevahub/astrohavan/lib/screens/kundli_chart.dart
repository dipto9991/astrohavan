import 'package:flutter/material.dart';
import '../theme.dart';

/// North Indian style chart: houses are fixed, numbers show the sign.
class KundliChart extends StatelessWidget {
  const KundliChart(
      {super.key, required this.lagnaSign, required this.houses});
  final int lagnaSign;

  /// Short planet names for each of the 12 houses.
  final List<List<String>> houses;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(painter: _ChartPainter(lagnaSign, houses)),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.lagnaSign, this.houses);
  final int lagnaSign;
  final List<List<String>> houses;

  // Centre of each house as a fraction of the chart, house 1 at the top.
  static const _centres = [
    Offset(.50, .25), Offset(.25, .10), Offset(.10, .25), Offset(.25, .50),
    Offset(.10, .75), Offset(.25, .90), Offset(.50, .75), Offset(.75, .90),
    Offset(.90, .75), Offset(.75, .50), Offset(.90, .25), Offset(.75, .10),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final line = Paint()
      ..color = kMaroon
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(Offset.zero & size, line);
    canvas.drawLine(Offset.zero, Offset(w, w), line);
    canvas.drawLine(Offset(w, 0), Offset(0, w), line);
    canvas.drawPath(
        Path()
          ..moveTo(w / 2, 0)
          ..lineTo(w, w / 2)
          ..lineTo(w / 2, w)
          ..lineTo(0, w / 2)
          ..close(),
        line);
    for (var i = 0; i < 12; i++) {
      final sign = (lagnaSign + i) % 12 + 1;
      final text = TextPainter(
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        text: TextSpan(
          style: TextStyle(color: kInk, fontSize: w * .032),
          children: [
            TextSpan(text: '$sign', style: const TextStyle(color: kMuted)),
            if (houses[i].isNotEmpty)
              TextSpan(
                  text: '\n${_rows(houses[i])}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      )..layout(maxWidth: w * .3);
      final centre = _centres[i] * w;
      text.paint(canvas, centre - Offset(text.width / 2, text.height / 2));
    }
  }

  static String _rows(List<String> names) => [
        for (var i = 0; i < names.length; i += 3)
          names.skip(i).take(3).join(' ')
      ].join('\n');

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.lagnaSign != lagnaSign || old.houses != houses;
}
