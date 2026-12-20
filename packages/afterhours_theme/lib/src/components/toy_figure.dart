import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens.dart';

/// What a character is doing. Each pose loops.
enum ToyPose { idle, wave, walk, cheer, sad, think }

enum ToyHair { spiky, bob, cap, bun, helmet, curls }

/// The look of one blocky toy character. Original design: square head
/// with rounded corners, boxy body, round mitten hands.
@immutable
class ToyLook {
  final Color skin;
  final Color shirt;
  final Color pants;
  final Color hairColor;
  final ToyHair hair;

  const ToyLook({
    required this.skin,
    required this.shirt,
    required this.pants,
    required this.hairColor,
    required this.hair,
  });

  static const skins = [
    Color(0xFFF6D2B0),
    Color(0xFFE8B48C),
    Color(0xFFC98D62),
    Color(0xFF9E6845),
    Color(0xFF6E4630),
  ];
  static const shirts = [
    AhColors.cyan,
    AhColors.pink,
    AhColors.lime,
    AhColors.purple,
    AhColors.orange,
    AhColors.success,
  ];
  static const pantsColors = [Color(0xFF2F3E8F), Color(0xFF3B3355), Color(0xFF5C4A3A), Color(0xFF1F6F6B)];
  static const hairColors = [Color(0xFF231A16), Color(0xFF4A2E1E), Color(0xFF8A5A2B), Color(0xFF1B1830)];

  /// Stable look from a name, so a person always looks the same.
  factory ToyLook.fromSeed(String seed) {
    var h = 0;
    for (final c in seed.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    int pick(int n, int shift) => (h >> shift) % n;
    return ToyLook(
      skin: skins[pick(skins.length, 1)],
      shirt: shirts[pick(shirts.length, 4)],
      pants: pantsColors[pick(pantsColors.length, 7)],
      hairColor: hairColors[pick(hairColors.length, 10)],
      hair: ToyHair.values[pick(ToyHair.values.length, 13)],
    );
  }

  ToyLook copyWith({ToyHair? hair, Color? shirt}) => ToyLook(
        skin: skin,
        shirt: shirt ?? this.shirt,
        pants: pants,
        hairColor: hairColor,
        hair: hair ?? this.hair,
      );
}

/// Animated full-body toy character.
class ToyFigure extends StatefulWidget {
  final ToyLook look;
  final ToyPose pose;
  final double height;

  /// Faces left instead of right.
  final bool flip;

  const ToyFigure({
    super.key,
    required this.look,
    this.pose = ToyPose.idle,
    this.height = 120,
    this.flip = false,
  });

  @override
  State<ToyFigure> createState() => _ToyFigureState();
}

class _ToyFigureState extends State<ToyFigure> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AhMotion.reduced(context)) {
      _c.stop();
      _c.value = 0.25;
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
  Widget build(BuildContext context) {
    final w = widget.height * 0.72;
    Widget paint = RepaintBoundary(
      child: CustomPaint(
        size: Size(w, widget.height),
        painter: ToyFigurePainter(widget.look, widget.pose, _c),
      ),
    );
    if (widget.flip) {
      paint = Transform(alignment: Alignment.center, transform: Matrix4.diagonal3Values(-1, 1, 1), child: paint);
    }
    return Semantics(image: true, label: 'Character', child: paint);
  }
}

/// Paints the character into a box of aspect 0.72 (width / height).
class ToyFigurePainter extends CustomPainter {
  final ToyLook look;
  final ToyPose pose;
  final Animation<double> anim;

  ToyFigurePainter(this.look, this.pose, this.anim) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final s = size.height / 160;
    canvas.save();
    canvas.scale(s);
    // The unit box is 115 wide, 160 tall. Centre x is 57.5.
    canvas.translate(57.5 - 50, 0);
    drawToyBody(canvas, look, pose, t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ToyFigurePainter old) => old.look != look || old.pose != pose;
}

Paint _fill(Color c) => Paint()..color = c;
final Paint _ink = Paint()
  ..color = AhColors.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = 3
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

void _shape(Canvas c, Path p, Color fill) {
  c.drawPath(p, _fill(fill));
  c.drawPath(p, _ink);
}

/// Draws the body in a 100 x 160 unit space, centred on x = 50.
void drawToyBody(Canvas c, ToyLook look, ToyPose pose, double t) {
  final w = t * math.pi * 2;
  var bob = math.sin(w * 2) * 1.5;
  var legA = 0.0, legB = 0.0;
  var armL = 0.25, armR = -0.25; // radians from hanging straight down
  var tilt = 0.0;
  var mood = 1.0; // 1 smile, -1 frown

  switch (pose) {
    case ToyPose.idle:
      armL = 0.18 + math.sin(w) * 0.05;
      armR = -0.18 - math.sin(w) * 0.05;
    case ToyPose.wave:
      armL = 0.18;
      armR = -2.5 + math.sin(w * 3) * 0.45;
      tilt = math.sin(w * 3) * 0.04;
    case ToyPose.walk:
      legA = math.sin(w * 2) * 0.42;
      legB = -legA;
      armL = -legA * 0.9;
      armR = legA * 0.9;
      bob = -math.sin(w * 4).abs() * 3;
    case ToyPose.cheer:
      final j = math.sin(w * 2).abs();
      bob = -j * 10;
      armL = 2.6 + math.sin(w * 4) * 0.25;
      armR = -2.6 - math.sin(w * 4) * 0.25;
      legA = 0.12 * j;
      legB = -0.12 * j;
    case ToyPose.sad:
      bob = 1 + math.sin(w) * 0.6;
      armL = 0.05;
      armR = -0.05;
      tilt = 0.12;
      mood = -1;
    case ToyPose.think:
      armL = 0.18;
      armR = -2.0;
      tilt = -0.08 + math.sin(w) * 0.03;
  }

  // Ground shadow.
  c.drawOval(Rect.fromCenter(center: const Offset(50, 157), width: 56 - bob.abs(), height: 6),
      _fill(AhColors.ink.withValues(alpha: 0.18)));

  c.save();
  c.translate(0, bob);

  // Legs, pivot at the hip.
  for (final (x, a) in [(39.0, legA), (61.0, legB)]) {
    c.save();
    c.translate(x, 110);
    c.rotate(a);
    final leg = Path()..addRRect(RRect.fromLTRBR(-10, 0, 10, 40, const Radius.circular(3)));
    _shape(c, leg, look.pants);
    final shoe = Path()..addRRect(RRect.fromLTRBR(-11, 36, 13, 46, const Radius.circular(5)));
    _shape(c, shoe, AhColors.ink);
    c.restore();
  }

  // Torso: trapezoid with a chest badge.
  final torso = Path()
    ..moveTo(32, 64)
    ..lineTo(68, 64)
    ..lineTo(76, 112)
    ..lineTo(24, 112)
    ..close();
  _shape(c, torso, look.shirt);
  c.drawLine(const Offset(26, 104), const Offset(74, 104), _ink);
  c.drawCircle(const Offset(58, 80), 4.5, _fill(AhColors.card));
  c.drawCircle(const Offset(58, 80), 4.5, _ink..strokeWidth = 2);
  _ink.strokeWidth = 3;

  // Arms, pivot at the shoulder.
  for (final (x, a) in [(30.0, armL), (70.0, armR)]) {
    c.save();
    c.translate(x, 70);
    c.rotate(a);
    final arm = Path()..addRRect(RRect.fromLTRBR(-6, -2, 6, 34, const Radius.circular(6)));
    _shape(c, arm, look.shirt);
    c.drawCircle(const Offset(0, 38), 7.5, _fill(look.skin));
    c.drawCircle(const Offset(0, 38), 7.5, _ink);
    c.restore();
  }

  // Head.
  c.save();
  c.translate(50, 62);
  c.rotate(tilt);
  c.translate(-50, -62);
  final neck = Path()..addRect(const Rect.fromLTRB(44, 56, 56, 66));
  _shape(c, neck, look.skin);
  drawToyHead(c, look, const Rect.fromLTRB(24, 10, 76, 60), t: t, mood: mood);
  c.restore();

  c.restore();
}

/// Draws a head (with hair) filling [r]. Used for full figures and avatars.
void drawToyHead(Canvas c, ToyLook look, Rect r, {double t = 0, double mood = 1}) {
  final u = r.width / 52; // design unit
  final ink = Paint()
    ..color = AhColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3 * u.clamp(0.6, 2)
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  void shape(Path p, Color fill) {
    c.drawPath(p, Paint()..color = fill);
    c.drawPath(p, ink);
  }

  // Hair that sits behind the head.
  if (look.hair == ToyHair.bob || look.hair == ToyHair.curls) {
    shape(
        Path()
          ..addRRect(RRect.fromRectAndRadius(
              Rect.fromLTRB(r.left - 4 * u, r.top - 3 * u, r.right + 4 * u, r.top + r.height * 0.85),
              Radius.circular(16 * u))),
        look.hairColor);
  }
  if (look.hair == ToyHair.bun) {
    final bun = Offset(r.center.dx, r.top - 6 * u);
    c.drawCircle(bun, 9 * u, Paint()..color = look.hairColor);
    c.drawCircle(bun, 9 * u, ink);
  }

  // Face block.
  shape(Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(13 * u))), look.skin);

  // Hair on top.
  switch (look.hair) {
    case ToyHair.spiky:
      final p = Path()..moveTo(r.left + 1 * u, r.top + 14 * u);
      final n = 5;
      for (var i = 0; i <= n; i++) {
        final x = r.left + r.width * i / n;
        p.lineTo(x, r.top - (i.isEven ? 8 : 2) * u);
        if (i < n) p.lineTo(x + r.width / n / 2, r.top + 6 * u);
      }
      p
        ..lineTo(r.right - 1 * u, r.top + 14 * u)
        ..quadraticBezierTo(r.center.dx, r.top + 6 * u, r.left + 1 * u, r.top + 14 * u)
        ..close();
      shape(p, look.hairColor);
    case ToyHair.bob:
    case ToyHair.curls:
    case ToyHair.bun:
      final p = Path()
        ..moveTo(r.left - 1 * u, r.top + 18 * u)
        ..quadraticBezierTo(r.left, r.top - 4 * u, r.center.dx, r.top - 4 * u)
        ..quadraticBezierTo(r.right, r.top - 4 * u, r.right + 1 * u, r.top + 18 * u)
        ..quadraticBezierTo(r.center.dx + 6 * u, r.top + 6 * u, r.center.dx - 4 * u, r.top + 10 * u)
        ..quadraticBezierTo(r.left + 8 * u, r.top + 12 * u, r.left - 1 * u, r.top + 18 * u)
        ..close();
      shape(p, look.hairColor);
      if (look.hair == ToyHair.curls) {
        for (var i = 0; i < 4; i++) {
          c.drawCircle(Offset(r.left + 8 * u + i * 12 * u, r.top + 1 * u), 6 * u, Paint()..color = look.hairColor);
          c.drawCircle(Offset(r.left + 8 * u + i * 12 * u, r.top + 1 * u), 6 * u, ink);
        }
      }
    case ToyHair.cap:
      final cap = Path()
        ..moveTo(r.left - 1 * u, r.top + 14 * u)
        ..quadraticBezierTo(r.left, r.top - 6 * u, r.center.dx, r.top - 6 * u)
        ..quadraticBezierTo(r.right, r.top - 6 * u, r.right + 1 * u, r.top + 14 * u)
        ..close();
      shape(cap, look.shirt);
      shape(
          Path()
            ..addRRect(RRect.fromLTRBR(r.center.dx, r.top + 10 * u, r.right + 14 * u, r.top + 17 * u,
                Radius.circular(4 * u))),
          look.shirt);
    case ToyHair.helmet:
      final hel = Path()
        ..moveTo(r.left - 3 * u, r.top + 20 * u)
        ..quadraticBezierTo(r.left - 3 * u, r.top - 8 * u, r.center.dx, r.top - 8 * u)
        ..quadraticBezierTo(r.right + 3 * u, r.top - 8 * u, r.right + 3 * u, r.top + 20 * u)
        ..close();
      shape(hel, AhColors.danger);
      c.drawLine(Offset(r.center.dx, r.top - 8 * u), Offset(r.center.dx, r.top + 18 * u), ink);
  }

  // Eyes with a blink near the end of each loop.
  final blink = (t % 1) > 0.93 ? 0.15 : 1.0;
  final eyeY = r.top + r.height * 0.52;
  final dx = r.width * 0.19;
  for (final x in [r.center.dx - dx, r.center.dx + dx]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, eyeY), width: 6.5 * u, height: 8.5 * u * blink),
        Paint()..color = AhColors.ink);
    if (blink > 0.5) c.drawCircle(Offset(x + 1.2 * u, eyeY - 1.8 * u), 1.4 * u, Paint()..color = AhColors.card);
  }
  // Cheeks.
  final cheek = Paint()..color = AhColors.pink.withValues(alpha: 0.45);
  c.drawCircle(Offset(r.center.dx - dx * 1.55, eyeY + 7 * u), 3.6 * u, cheek);
  c.drawCircle(Offset(r.center.dx + dx * 1.55, eyeY + 7 * u), 3.6 * u, cheek);
  // Mouth.
  final my = eyeY + 9 * u;
  final mouth = Path()
    ..moveTo(r.center.dx - 7 * u, my)
    ..quadraticBezierTo(r.center.dx, my + 7 * u * mood, r.center.dx + 7 * u, my);
  c.drawPath(mouth, ink);
}

/// Round avatar showing a toy character's head.
class ToyAvatar extends StatelessWidget {
  final ToyLook look;
  final double size;
  final Color? background;
  final bool ring;

  const ToyAvatar({super.key, required this.look, this.size = 44, this.background, this.ring = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background ?? Color.lerp(look.shirt, AhColors.card, 0.55),
        border: Border.all(color: ring ? AhColors.cyan : AhColors.ink, width: ring ? 3.5 : AhStroke.regular),
      ),
      child: ClipOval(child: CustomPaint(painter: _HeadPainter(look))),
    );
  }
}

class _HeadPainter extends CustomPainter {
  final ToyLook look;
  _HeadPainter(this.look);
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width * 0.58;
    final r = Rect.fromLTWH((s.width - w) / 2, s.height * 0.26, w, w * 0.94);
    // Shoulders.
    final body = Path()
      ..addRRect(RRect.fromLTRBR(s.width * 0.14, s.height * 0.82, s.width * 0.86, s.height * 1.3,
          Radius.circular(s.width * 0.2)));
    canvas.drawPath(body, Paint()..color = look.shirt);
    canvas.drawPath(
        body,
        Paint()
          ..color = AhColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = (s.width / 26).clamp(1.2, 3));
    drawToyHead(canvas, look, r, t: 0.3);
  }

  @override
  bool shouldRepaint(_HeadPainter old) => old.look != look;
}
