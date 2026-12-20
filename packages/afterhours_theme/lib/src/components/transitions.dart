import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// Page change as a comic panel: the new page wipes in behind a slanted
/// ink edge and lands with a small overshoot. The old page slides back a
/// little. Under reduced motion it is a plain cut.
class ComicPageTransitionsBuilder extends PageTransitionsBuilder {
  const ComicPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return ComicPanelTransition(animation: animation, secondary: secondaryAnimation, child: child);
  }
}

class ComicPanelTransition extends StatelessWidget {
  final Animation<double> animation;
  final Animation<double> secondary;
  final Widget child;
  const ComicPanelTransition(
      {super.key, required this.animation, required this.secondary, required this.child});

  @override
  Widget build(BuildContext context) {
    if (AhMotion.reduced(context)) return child;
    final wipe = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final land = CurvedAnimation(parent: animation, curve: AhMotion.bouncy, reverseCurve: Curves.easeIn);
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondary]),
      child: child,
      builder: (context, child) {
        final t = wipe.value;
        final back = Curves.easeOut.transform(secondary.value);
        Widget page = Transform.translate(
          offset: Offset(-40 * back, 0),
          child: child,
        );
        if (t < 1) {
          page = Transform.scale(
            scale: 0.94 + 0.06 * land.value.clamp(0, 1.04),
            child: Transform.rotate(
              angle: (1 - land.value.clamp(0, 1)) * -0.025,
              child: ClipPath(clipper: _SlantClipper(t), child: page),
            ),
          );
          page = CustomPaint(foregroundPainter: _EdgePainter(t), child: page);
        }
        return page;
      },
    );
  }
}

Path _slant(Size s, double t) {
  // Edge runs from bottom-left to top-right and sweeps across the screen.
  const lean = 0.35;
  final x = (s.width * (1 + lean)) * t;
  return Path()
    ..moveTo(0, 0)
    ..lineTo(x, 0)
    ..lineTo(x - s.width * lean, s.height)
    ..lineTo(0, s.height)
    ..close();
}

class _SlantClipper extends CustomClipper<Path> {
  final double t;
  _SlantClipper(this.t);
  @override
  Path getClip(Size size) => _slant(size, t);
  @override
  bool shouldReclip(_SlantClipper old) => old.t != t;
}

class _EdgePainter extends CustomPainter {
  final double t;
  _EdgePainter(this.t);
  @override
  void paint(Canvas canvas, Size s) {
    if (t <= 0 || t >= 1) return;
    const lean = 0.35;
    final x = (s.width * (1 + lean)) * t;
    final p = Paint()
      ..color = AhColors.ink
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(x, 0), Offset(x - s.width * lean, s.height), p);
    // Speed lines trailing the edge.
    final lines = Paint()
      ..color = AhColors.ink.withValues(alpha: 0.5 * math.sin(t * math.pi))
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final y = s.height * (0.12 + i * 0.15);
      final ex = x - s.width * lean * (y / s.height);
      canvas.drawLine(Offset(ex + 10, y), Offset(ex + 40 + (i.isEven ? 24 : 0), y), lines);
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.t != t;
}

/// Route with the comic panel transition, for pushes made in code.
Route<T> comicRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (context, a, s, child) =>
          ComicPanelTransition(animation: a, secondary: s, child: child),
    );
