import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../typography.dart';
import 'toy_figure.dart';

// ---------------------------------------------------------------------------
// Looping driver shared by the animated comic pieces.

/// Builds [builder] with a looping 0..1 value. Stops under reduced motion.
class ComicLoop extends StatefulWidget {
  final Duration period;
  final Widget Function(BuildContext context, Animation<double> t) builder;
  const ComicLoop({super.key, this.period = const Duration(milliseconds: 1800), required this.builder});

  @override
  State<ComicLoop> createState() => _ComicLoopState();
}

class _ComicLoopState extends State<ComicLoop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AhMotion.reduced(context)) {
      _c.stop();
      _c.value = 0.3;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _c);
}

// ---------------------------------------------------------------------------
// Doodles: hand-drawn marks with a "boiling line" wobble (redrawn 8 times a
// second, like hand-animated cartoons) and an optional draw-on.

enum DoodleKind { star, spark, squiggle, swirl, heart, bolt, cloud, arrow, plus, loop, zigzag }

class Doodle extends StatelessWidget {
  final DoodleKind kind;
  final Color color;
  final double size;

  /// Fill colour for closed shapes (star, heart, bolt, cloud).
  final Color? fill;
  final double rotation;

  const Doodle(this.kind, {super.key, this.color = AhColors.ink, this.size = 32, this.fill, this.rotation = 0});

  @override
  Widget build(BuildContext context) {
    return ComicLoop(
      period: const Duration(milliseconds: 2000),
      builder: (context, t) => Transform.rotate(
        angle: rotation,
        child: RepaintBoundary(
          child: CustomPaint(size: Size.square(size), painter: DoodlePainter(kind, color, fill, t)),
        ),
      ),
    );
  }
}

class DoodlePainter extends CustomPainter {
  final DoodleKind kind;
  final Color color;
  final Color? fill;
  final Animation<double> anim;
  int _lastFrame = -1;

  DoodlePainter(this.kind, this.color, this.fill, this.anim) : super(repaint: anim);

  int get frame => (anim.value * 16).floor();

  @override
  void paint(Canvas canvas, Size s) {
    _lastFrame = frame;
    final rnd = math.Random(frame * 7919 + kind.index);
    Offset j(double x, double y) =>
        Offset(x * s.width + (rnd.nextDouble() - 0.5) * s.width * 0.04,
            y * s.height + (rnd.nextDouble() - 0.5) * s.height * 0.04);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, s.width / 14)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final p = Path();
    var closed = false;
    switch (kind) {
      case DoodleKind.star:
        for (var i = 0; i < 10; i++) {
          final a = -math.pi / 2 + i * math.pi / 5;
          final r = i.isEven ? 0.46 : 0.2;
          final o = j(0.5 + math.cos(a) * r, 0.52 + math.sin(a) * r);
          i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        closed = true;
      case DoodleKind.spark:
        for (final a in [-2.4, -1.57, -0.74]) {
          final a0 = j(0.5 + math.cos(a) * 0.18, 0.8 + math.sin(a) * 0.18);
          final a1 = j(0.5 + math.cos(a) * 0.48, 0.8 + math.sin(a) * 0.62);
          p
            ..moveTo(a0.dx, a0.dy)
            ..lineTo(a1.dx, a1.dy);
        }
      case DoodleKind.squiggle:
        final a = j(0.05, 0.5);
        p.moveTo(a.dx, a.dy);
        for (var i = 1; i <= 4; i++) {
          final c = j(0.05 + (i - 0.5) * 0.225, i.isOdd ? 0.2 : 0.8);
          final e = j(0.05 + i * 0.225, 0.5);
          p.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
        }
      case DoodleKind.swirl:
        final c0 = j(0.5, 0.5);
        p.moveTo(c0.dx, c0.dy);
        for (var i = 1; i <= 40; i++) {
          final a = i * 0.45;
          final r = 0.012 * i;
          final o = j(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r);
          p.lineTo(o.dx, o.dy);
        }
      case DoodleKind.heart:
        final top = j(0.5, 0.32);
        final bot = j(0.5, 0.88);
        p
          ..moveTo(top.dx, top.dy)
          ..cubicTo(j(0.5, 0.05).dx, j(0.5, 0.05).dy, j(0.02, 0.1).dx, j(0.02, 0.1).dy, j(0.08, 0.42).dx,
              j(0.08, 0.42).dy)
          ..quadraticBezierTo(j(0.18, 0.66).dx, j(0.18, 0.66).dy, bot.dx, bot.dy)
          ..quadraticBezierTo(j(0.82, 0.66).dx, j(0.82, 0.66).dy, j(0.92, 0.42).dx, j(0.92, 0.42).dy)
          ..cubicTo(j(0.98, 0.1).dx, j(0.98, 0.1).dy, j(0.5, 0.05).dx, j(0.5, 0.05).dy, top.dx, top.dy);
        closed = true;
      case DoodleKind.bolt:
        final pts = [j(0.58, 0.02), j(0.18, 0.56), j(0.46, 0.56), j(0.36, 0.98), j(0.82, 0.4), j(0.54, 0.4), j(0.66, 0.02)];
        p.moveTo(pts.first.dx, pts.first.dy);
        for (final o in pts.skip(1)) {
          p.lineTo(o.dx, o.dy);
        }
        closed = true;
      case DoodleKind.cloud:
        final c = [j(0.28, 0.6), j(0.45, 0.42), j(0.68, 0.5), j(0.78, 0.66)];
        p.addOval(Rect.fromCircle(center: c[0], radius: s.width * 0.18));
        p.addOval(Rect.fromCircle(center: c[1], radius: s.width * 0.22));
        p.addOval(Rect.fromCircle(center: c[2], radius: s.width * 0.2));
        p.addOval(Rect.fromCircle(center: c[3], radius: s.width * 0.14));
        closed = true;
      case DoodleKind.arrow:
        final a = j(0.08, 0.7);
        final b = j(0.86, 0.3);
        p
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(j(0.4, 0.1).dx, j(0.4, 0.1).dy, b.dx, b.dy);
        final h1 = j(0.62, 0.24);
        final h2 = j(0.8, 0.52);
        p
          ..moveTo(h1.dx, h1.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(h2.dx, h2.dy);
      case DoodleKind.plus:
        final a = j(0.5, 0.1), b = j(0.5, 0.9), c = j(0.1, 0.5), d = j(0.9, 0.5);
        p
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..moveTo(c.dx, c.dy)
          ..lineTo(d.dx, d.dy);
      case DoodleKind.loop:
        final a = j(0.04, 0.7);
        p.moveTo(a.dx, a.dy);
        p.cubicTo(j(0.4, 0.95).dx, j(0.4, 0.95).dy, j(0.7, 0.1).dx, j(0.7, 0.1).dy, j(0.45, 0.2).dx, j(0.45, 0.2).dy);
        p.cubicTo(j(0.2, 0.3).dx, j(0.2, 0.3).dy, j(0.6, 0.9).dx, j(0.6, 0.9).dy, j(0.96, 0.6).dx, j(0.96, 0.6).dy);
      case DoodleKind.zigzag:
        final a = j(0.02, 0.6);
        p.moveTo(a.dx, a.dy);
        for (var i = 1; i <= 6; i++) {
          final o = j(0.02 + i * 0.16, i.isOdd ? 0.35 : 0.65);
          p.lineTo(o.dx, o.dy);
        }
    }
    if (closed && kind != DoodleKind.cloud) p.close();
    if (closed && fill != null) canvas.drawPath(p, Paint()..color = fill!);
    canvas.drawPath(p, stroke);
  }

  @override
  bool shouldRepaint(DoodlePainter old) => old._lastFrame != frame || old.kind != kind;
}

// ---------------------------------------------------------------------------
// Halftone and paper.

/// Newsprint dots, denser towards one corner. Static, cached by a
/// RepaintBoundary.
class HalftonePainter extends CustomPainter {
  final Color color;
  final Alignment focus;
  final double spacing;
  final double maxRadius;
  const HalftonePainter({
    this.color = const Color(0x22FF6FB1),
    this.focus = Alignment.topRight,
    this.spacing = 14,
    this.maxRadius = 4.2,
  });

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    final f = focus.alongSize(s);
    final reach = s.longestSide * 0.75;
    for (var y = 0.0; y < s.height + spacing; y += spacing) {
      final odd = ((y / spacing).round()).isOdd;
      for (var x = odd ? spacing / 2 : 0.0; x < s.width + spacing; x += spacing) {
        final d = (Offset(x, y) - f).distance / reach;
        final r = maxRadius * (1 - d);
        if (r > 0.4) canvas.drawCircle(Offset(x, y), r, p);
      }
    }
  }

  @override
  bool shouldRepaint(HalftonePainter old) =>
      old.color != color || old.focus != focus || old.spacing != spacing;
}

/// Paper page background with halftone dots in a corner.
class ComicPaper extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color dots;
  final Alignment focus;
  const ComicPaper({
    super.key,
    required this.child,
    this.color = AhColors.background,
    this.dots = const Color(0x1FFF6FB1),
    this.focus = Alignment.topRight,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Stack(children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: HalftonePainter(color: dots, focus: focus))),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Bubbles and action words.

/// Spiky "POW" burst with lettering. Pops in with overshoot, then pulses.
class ComicBurst extends StatefulWidget {
  final String text;
  final Color color;
  final double size;
  final double rotation;
  const ComicBurst(this.text,
      {super.key, this.color = AhColors.lime, this.size = 120, this.rotation = -0.12});

  @override
  State<ComicBurst> createState() => _ComicBurstState();
}

class _ComicBurstState extends State<ComicBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AhMotion.reduced(context)) {
      _c.value = 1;
    } else if (_c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(parent: _c, curve: AhMotion.pop);
    return ScaleTransition(
      scale: scale,
      child: Transform.rotate(
        angle: widget.rotation,
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(
            painter: _BurstPainter(widget.color),
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(widget.size * 0.2),
                child: FittedBox(
                  child: Text(widget.text,
                      textAlign: TextAlign.center,
                      style: AhText.displayM.copyWith(
                        color: AhColors.ink,
                        shadows: const [Shadow(color: AhColors.card, offset: Offset(2, 2))],
                      )),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final Color color;
  _BurstPainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final p = Path();
    const n = 14;
    for (var i = 0; i < n * 2; i++) {
      final a = i * math.pi / n;
      final r = (i.isEven ? 0.5 : 0.36 + (i % 4 == 1 ? 0.03 : 0)) * s.width;
      final o = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    canvas.drawPath(p.shift(const Offset(4, 4)), Paint()..color = AhColors.ink);
    canvas.drawPath(p, Paint()..color = color);
    canvas.drawPath(
        p,
        Paint()
          ..color = AhColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.color != color;
}

enum BubbleTail { bottomLeft, bottomRight, left, none }

/// Speech bubble with an ink outline and a tail.
class SpeechBubble extends StatelessWidget {
  final Widget child;
  final BubbleTail tail;
  final Color color;
  final EdgeInsetsGeometry padding;
  const SpeechBubble({
    super.key,
    required this.child,
    this.tail = BubbleTail.bottomLeft,
    this.color = AhColors.card,
    this.padding = const EdgeInsets.fromLTRB(14, 10, 14, 10),
  });

  @override
  Widget build(BuildContext context) {
    final tailPad = switch (tail) {
      BubbleTail.left => const EdgeInsets.only(left: 12),
      BubbleTail.none => EdgeInsets.zero,
      _ => const EdgeInsets.only(bottom: 14),
    };
    return CustomPaint(
      painter: _BubblePainter(tail, color),
      child: Padding(padding: tailPad.add(padding), child: child),
    );
  }
}

class _BubblePainter extends CustomPainter {
  final BubbleTail tail;
  final Color color;
  _BubblePainter(this.tail, this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final body = switch (tail) {
      BubbleTail.left => Rect.fromLTRB(12, 0, s.width, s.height),
      BubbleTail.none => Offset.zero & s,
      _ => Rect.fromLTRB(0, 0, s.width, s.height - 14),
    };
    final p = Path()..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(18)));
    final t = Path();
    switch (tail) {
      case BubbleTail.bottomLeft:
        t
          ..moveTo(22, body.bottom - 2)
          ..lineTo(14, s.height)
          ..lineTo(42, body.bottom - 2);
      case BubbleTail.bottomRight:
        t
          ..moveTo(s.width - 42, body.bottom - 2)
          ..lineTo(s.width - 14, s.height)
          ..lineTo(s.width - 22, body.bottom - 2);
      case BubbleTail.left:
        t
          ..moveTo(14, body.center.dy - 10)
          ..lineTo(0, body.center.dy + 6)
          ..lineTo(14, body.center.dy + 6);
      case BubbleTail.none:
        break;
    }
    final shape = Path.combine(PathOperation.union, p, t..close());
    canvas.drawPath(shape.shift(const Offset(3, 3)), Paint()..color = AhColors.ink);
    canvas.drawPath(shape, Paint()..color = color);
    canvas.drawPath(
        shape,
        Paint()
          ..color = AhColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.tail != tail || old.color != color;
}

/// Lettering with a thick ink outline and drop shadow, for hero words.
class ComicTitle extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Color fill;
  final TextAlign align;
  const ComicTitle(this.text, {super.key, this.style, this.fill = AhColors.lime, this.align = TextAlign.start});

  @override
  Widget build(BuildContext context) {
    final base = (style ?? AhText.displayL);
    return Stack(children: [
      Transform.translate(
        offset: const Offset(3, 4),
        child: Text(text, textAlign: align, style: base.copyWith(color: AhColors.ink)),
      ),
      Text(text,
          textAlign: align,
          style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 5
                ..strokeJoin = StrokeJoin.round
                ..color = AhColors.ink)),
      Text(text, textAlign: align, style: base.copyWith(color: fill)),
    ]);
  }
}

/// Wiggles its child a little, for stickers and bursts.
class Wobble extends StatelessWidget {
  final Widget child;
  final double angle;
  final Duration period;
  const Wobble({super.key, required this.child, this.angle = 0.05, this.period = const Duration(milliseconds: 1400)});

  @override
  Widget build(BuildContext context) => ComicLoop(
        period: period,
        builder: (context, t) => AnimatedBuilder(
          animation: t,
          child: child,
          builder: (context, child) =>
              Transform.rotate(angle: math.sin(t.value * math.pi * 2) * angle, child: child),
        ),
      );
}

/// Floats its child up and down.
class Bob extends StatelessWidget {
  final Widget child;
  final double distance;
  final Duration period;
  final double phase;
  const Bob(
      {super.key,
      required this.child,
      this.distance = 6,
      this.period = const Duration(milliseconds: 2200),
      this.phase = 0});

  @override
  Widget build(BuildContext context) => ComicLoop(
        period: period,
        builder: (context, t) => AnimatedBuilder(
          animation: t,
          child: child,
          builder: (context, child) => Transform.translate(
              offset: Offset(0, math.sin((t.value + phase) * math.pi * 2) * distance), child: child),
        ),
      );
}

// ---------------------------------------------------------------------------
// Vehicles.

/// Side-view toy car (or scooter) with the people inside. Wheels spin and
/// the body bounces while [moving].
class ToyCar extends StatelessWidget {
  final List<ToyLook> riders;
  final Color color;
  final double width;
  final bool moving;
  final bool bike;

  const ToyCar({
    super.key,
    this.riders = const [],
    this.color = AhColors.cyan,
    this.width = 160,
    this.moving = true,
    this.bike = false,
  });

  @override
  Widget build(BuildContext context) {
    return ComicLoop(
      period: const Duration(milliseconds: 900),
      builder: (context, t) => RepaintBoundary(
        child: CustomPaint(
          size: Size(width, width * 0.62),
          painter: _CarPainter(riders, color, moving ? t : const AlwaysStoppedAnimation(0), bike),
        ),
      ),
    );
  }
}

class _CarPainter extends CustomPainter {
  final List<ToyLook> riders;
  final Color color;
  final Animation<double> anim;
  final bool bike;
  _CarPainter(this.riders, this.color, this.anim, this.bike) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final s = size.width / 160;
    canvas.save();
    canvas.scale(s);
    final ink = Paint()
      ..color = AhColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    void shape(Path p, Color fill) {
      canvas.drawPath(p, Paint()..color = fill);
      canvas.drawPath(p, ink);
    }

    final bounce = math.sin(t * math.pi * 4).abs() * 2;
    // Ground shadow and speed lines.
    canvas.drawOval(Rect.fromCenter(center: const Offset(82, 96), width: 140, height: 8),
        Paint()..color = AhColors.ink.withValues(alpha: 0.18));
    if (t > 0) {
      final lines = Paint()
        ..color = AhColors.ink
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final x = -4.0 - ((t * 3 + i * 0.33) % 1) * 10;
        canvas.drawLine(Offset(x, 48.0 + i * 12), Offset(x - 14 + i * 3, 48.0 + i * 12), lines);
      }
    }

    void wheel(Offset c, double r) {
      canvas.drawCircle(c, r, Paint()..color = AhColors.ink);
      canvas.drawCircle(c, r * 0.5, Paint()..color = AhColors.card);
      final a = t * math.pi * 2 * 2;
      final spoke = Paint()
        ..color = AhColors.ink
        ..strokeWidth = 2;
      for (var i = 0; i < 3; i++) {
        final aa = a + i * math.pi * 2 / 3;
        canvas.drawLine(c, c + Offset(math.cos(aa), math.sin(aa)) * r * 0.5, spoke);
      }
    }

    if (bike) {
      canvas.save();
      canvas.translate(0, -bounce);
      final body = Path()
        ..moveTo(40, 80)
        ..lineTo(70, 62)
        ..lineTo(118, 62)
        ..lineTo(126, 80)
        ..close();
      shape(body, color);
      shape(Path()..addRRect(RRect.fromLTRBR(116, 30, 124, 66, const Radius.circular(3))), AhColors.ink);
      shape(Path()..addRRect(RRect.fromLTRBR(108, 26, 132, 34, const Radius.circular(4))), color);
      if (riders.isNotEmpty) {
        canvas.save();
        canvas.translate(52, -12);
        canvas.scale(0.55);
        drawToyBody(canvas, riders.first.copyWith(hair: ToyHair.helmet), ToyPose.idle, t * 0.2);
        canvas.restore();
      }
      canvas.restore();
      wheel(const Offset(46, 86), 12);
      wheel(const Offset(124, 86), 12);
      canvas.restore();
      return;
    }

    canvas.save();
    canvas.translate(0, -bounce);
    // Cabin with windows and heads.
    final cabin = Path()
      ..moveTo(38, 46)
      ..lineTo(52, 16)
      ..lineTo(112, 16)
      ..lineTo(130, 46)
      ..close();
    shape(cabin, color);
    final win = Path()
      ..moveTo(48, 44)
      ..lineTo(58, 22)
      ..lineTo(106, 22)
      ..lineTo(120, 44)
      ..close();
    canvas.drawPath(win, Paint()..color = const Color(0xFFDDF3FF));
    canvas.save();
    canvas.clipPath(win);
    final heads = riders.take(3).toList();
    for (var i = 0; i < heads.length; i++) {
      final x = 64.0 + i * 20;
      final hb = math.sin((t + i * 0.3) * math.pi * 4) * 1.2;
      drawToyHead(canvas, heads[i], Rect.fromLTWH(x - 9, 26 + hb, 18, 17), t: t);
    }
    canvas.restore();
    canvas.drawPath(win, ink);
    canvas.drawLine(const Offset(84, 22), const Offset(84, 44), ink);
    // Body.
    final body = Path()..addRRect(RRect.fromLTRBR(14, 44, 154, 82, const Radius.circular(12)));
    shape(body, color);
    canvas.drawLine(const Offset(84, 48), const Offset(84, 78), ink);
    shape(Path()..addRRect(RRect.fromLTRBR(140, 52, 154, 62, const Radius.circular(3))), AhColors.lime);
    shape(Path()..addRRect(RRect.fromLTRBR(14, 52, 24, 62, const Radius.circular(3))), AhColors.danger);
    canvas.drawLine(const Offset(92, 56), const Offset(102, 56), ink);
    canvas.restore();
    wheel(const Offset(44, 84), 14);
    wheel(const Offset(126, 84), 14);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CarPainter old) => old.riders != riders || old.color != color || old.bike != bike;
}
