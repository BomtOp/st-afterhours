import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../typography.dart';

/// Animated compatibility or reliability ring. [value] is 0 to 1 and must
/// come from the engine's computed score, never a made-up number.
class ScoreRing extends StatelessWidget {
  final double value;
  final String label;
  final double size;
  final double stroke;

  const ScoreRing({
    super.key,
    required this.value,
    required this.label,
    this.size = 112,
    this.stroke = 8,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return Semantics(
      label: '$label ${(v * 100).round()} percent',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: AhMotion.of(context, AhMotion.reveal),
        curve: AhMotion.emphasized,
        builder: (context, t, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingPainter(t, stroke),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${(t * 100).round()}%',
                    style: AhText.numberL.copyWith(fontSize: (size * 0.26).clamp(15, 34))),
                if (size >= 76) ...[
                  const SizedBox(height: 1),
                  Text(label, style: AhText.caption.copyWith(fontSize: (size * 0.12).clamp(10, 13)),
                      textAlign: TextAlign.center),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double t;
  final double stroke;
  _RingPainter(this.t, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    // Comic dial: ink ring, yellow track, blue fill, ink tick at the tip.
    final ink = Paint()
      ..color = AhColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 5;
    canvas.drawArc(rect, 0, math.pi * 2, false, ink);
    final track = Paint()
      ..color = AhColors.limeSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    canvas.drawCircle(rect.center, rect.width / 2 - stroke / 2 - 2.5,
        Paint()..color = AhColors.card);
    canvas.drawCircle(
        rect.center,
        rect.width / 2 - stroke / 2 - 2.5,
        Paint()
          ..color = AhColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    if (t <= 0) return;
    final sweep = math.pi * 2 * t;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AhColors.cyan;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arc);
    final a = -math.pi / 2 + sweep;
    final r = rect.width / 2;
    final c = rect.center;
    canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * (r - stroke / 2 - 2),
        c + Offset(math.cos(a), math.sin(a)) * (r + stroke / 2 + 2),
        Paint()
          ..color = AhColors.ink
          ..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.stroke != stroke;
}

/// Horizontal bar for one component of a match breakdown.
class ScoreBar extends StatelessWidget {
  final String label;
  final double value;
  final String valueText;

  const ScoreBar({super.key, required this.label, required this.value, required this.valueText});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AhSpace.xs),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: AhText.secondary)),
          Text(valueText, style: AhText.numberS),
        ]),
        const SizedBox(height: AhSpace.xs),
        Container(
          height: 12,
          decoration: BoxDecoration(
            borderRadius: AhRadius.pillAll,
            border: Border.all(color: AhColors.ink, width: 2),
          ),
          child: ClipRRect(
          borderRadius: AhRadius.pillAll,
          child: SizedBox(
            width: double.infinity,
            height: 8,
            child: Stack(children: [
              const Positioned.fill(child: ColoredBox(color: AhColors.cardRaised)),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: v),
                duration: AhMotion.of(context, AhMotion.reveal),
                curve: AhMotion.emphasized,
                builder: (context, t, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: t,
                  heightFactor: 1,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(gradient: AhColors.accentGradient),
                  ),
                ),
              ),
            ]),
          ),
        ),
        ),
      ]),
    );
  }
}

/// Number that rolls up to its value: fares, savings, points.
class RollingNumber extends StatelessWidget {
  final num value;
  final String Function(num v) format;
  final TextStyle? style;

  const RollingNumber({super.key, required this.value, required this.format, this.style});

  /// Whole rupees with Indian digit grouping, e.g. ₹1,24,500.
  static String rupees(num v) => '₹${groupIndian(v.round())}';

  static String groupIndian(int n) {
    final neg = n < 0;
    var s = n.abs().toString();
    if (s.length > 3) {
      final last3 = s.substring(s.length - 3);
      var rest = s.substring(0, s.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      s = '${parts.join(',')},$last3';
    }
    return neg ? '-$s' : s;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: AhMotion.of(context, AhMotion.reveal),
      curve: AhMotion.emphasized,
      builder: (context, v, _) => Text(
        format(v),
        style: style ?? AhText.numberL,
        semanticsLabel: format(value),
      ),
    );
  }
}
