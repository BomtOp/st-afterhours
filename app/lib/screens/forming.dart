import 'dart:math' as math;

import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'shell.dart';

/// The signature moment: solo attendees converge into one squad, a burst
/// names it, and the squad's cohesion counts up.
class SquadFormingScreen extends StatefulWidget {
  final String eventId;
  const SquadFormingScreen({super.key, required this.eventId});

  @override
  State<SquadFormingScreen> createState() => _SquadFormingScreenState();
}

class _SquadFormingScreenState extends State<SquadFormingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: AhMotion.signature);
  late SquadProposal _proposal;
  final Set<String> _excluded = {};
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _propose();
  }

  void _propose() {
    final store = StoreScope.read(context);
    _proposal = store.engine.formSquad(store.me, store.event(widget.eventId), exclude: _excluded);
    if (AhMotion.reduced(context)) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final e = store.event(widget.eventId);
    final p = _proposal;
    final others = p.members.where((m) => m.id != store.me.id).toList();
    return PageScaffold(
      title: 'Solo to squad',
      bottom: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(children: [
          Expanded(
            flex: 2,
            child: AhButton(
              label: 'Shuffle',
              icon: Icons.shuffle_rounded,
              variant: AhButtonVariant.ghost,
              onPressed: _c.value < 1 || others.length < 2
                  ? null
                  : () async => setState(() {
                        _excluded.add(others.last.id);
                        _propose();
                      }),
            ),
          ),
          const SizedBox(width: AhSpace.sm),
          Expanded(
            flex: 3,
            child: AhButton(
              label: 'Join the squad',
              icon: Icons.check_rounded,
              onPressed: _c.value < 1
                  ? null
                  : () async {
                      store.joinSquad(p, e);
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      shellKey.currentState?.select(Tabs.squad);
                    },
            ),
          ),
        ]),
      ),
      child: ListView(padding: const EdgeInsets.fromLTRB(AhSpace.page, 0, AhSpace.page, AhSpace.xl), children: [
        Text('Finding solo attendees at ${e.title} who fit you and each other.', style: AhText.secondary),
        const SizedBox(height: AhSpace.sm),
        SizedBox(
          height: 330,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => _Convergence(t: _c.value, me: store.me, others: others, cohesion: p.cohesion),
          ),
        ),
        AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = ((_c.value - 0.75) / 0.25).clamp(0.0, 1.0);
            return Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child));
          },
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: ComicTitle(p.name.toUpperCase(), style: AhText.title, align: TextAlign.center)),
            const SizedBox(height: AhSpace.xs),
            Center(
              child: Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
                for (final s in p.sharedInterests.take(4)) AhPill(s, tone: PillTone.lime),
              ]),
            ),
            const SizedBox(height: AhSpace.md),
            for (final m in others) ...[
              _MemberRow(store.engine.compatibility(store.me, m, event: e)),
              const SizedBox(height: AhSpace.xs),
            ],
            const SizedBox(height: AhSpace.xs),
            SpeechBubble(
              tail: BubbleTail.none,
              child: Text(
                'Everyone here registered solo and asked for company. The squad was picked to maximise how well '
                'all ${p.members.length} of you fit together, not just with you.',
                style: AhText.secondary,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _MemberRow extends StatelessWidget {
  final Compatibility c;
  const _MemberRow(this.c);

  @override
  Widget build(BuildContext context) {
    return AhCard(
      padding: const EdgeInsets.all(AhSpace.sm),
      child: Row(children: [
        Avatar(c.other, size: 42),
        const SizedBox(width: AhSpace.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.other.name, style: AhText.bodyStrong),
            Text(c.reasons.isEmpty ? c.other.course : c.reasons.first.text,
                style: AhText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        Text('${c.percent}%', style: AhText.numberM),
      ]),
    );
  }
}

class _Convergence extends StatelessWidget {
  final double t;
  final Student me;
  final List<Student> others;
  final double cohesion;
  const _Convergence({required this.t, required this.me, required this.others, required this.cohesion});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      final center = Offset(w / 2, h / 2 - 10);
      final move = AhMotion.emphasized.transform((t / 0.6).clamp(0.0, 1.0));
      final burstT = ((t - 0.62) / 0.38).clamp(0.0, 1.0);
      final n = others.length;
      final ring = math.min(w, h) * 0.33;
      final starts = <Offset>[];
      final ends = <Offset>[];
      for (var i = 0; i < n; i++) {
        // Diamond layout keeps the corners free for the ring and the burst.
        final ang = -math.pi / 2 + i * 2 * math.pi / n;
        starts.add(Offset(i.isEven ? -40 : w + 40, i < n / 2 ? 0 : h));
        ends.add(center + Offset(math.cos(ang), math.sin(ang)) * ring);
      }
      Offset at(int i) {
        final s = starts[i], e = ends[i];
        // Curve in along a slight arc.
        final mid = Offset.lerp(s, e, 0.5)! + Offset(0, -40);
        final u = move;
        return s * (1 - u) * (1 - u) + mid * 2 * (1 - u) * u + e * u * u;
      }

      return Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _LinksPainter(
              center: center,
              points: [for (var i = 0; i < n; i++) at(i)],
              progress: ((t - 0.45) / 0.3).clamp(0.0, 1.0),
            ),
          ),
        ),
        for (var i = 0; i < n; i++)
          Positioned(
            left: at(i).dx - 30,
            top: at(i).dy - 44,
            child: Column(children: [
              ToyFigure(
                  look: Avatar.lookFor(others[i]),
                  pose: move < 1 ? ToyPose.walk : ToyPose.cheer,
                  height: 72,
                  flip: starts[i].dx > center.dx),
              Text(others[i].firstName, style: AhText.caption.copyWith(color: AhColors.ink)),
            ]),
          ),
        Positioned(
          left: center.dx - 40,
          top: center.dy - 56,
          child: Column(children: [
            ToyFigure(look: Avatar.lookFor(me), pose: move < 1 ? ToyPose.think : ToyPose.wave, height: 92),
            Text('You', style: AhText.bodyStrong),
          ]),
        ),
        if (burstT > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Opacity(opacity: burstT, child: const ComicBurst('SQUAD UP!', size: 116, color: AhColors.pink)),
          ),
        if (burstT > 0)
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              decoration: const BoxDecoration(color: AhColors.card, shape: BoxShape.circle),
              child: ScoreRing(value: cohesion, label: 'in sync', size: 92),
            ),
          ),
      ]);
    });
  }
}

class _LinksPainter extends CustomPainter {
  final Offset center;
  final List<Offset> points;
  final double progress;
  _LinksPainter({required this.center, required this.points, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final paint = Paint()
      ..color = AhColors.ink
      ..strokeWidth = AhStroke.regular
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final glow = Paint()
      ..color = AhColors.lime
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      final b = points[(i + 1) % points.length];
      final end = Offset.lerp(a, b, progress)!;
      canvas.drawLine(a, end, glow);
      canvas.drawLine(a, end, paint);
      final spoke = Offset.lerp(a, center, progress)!;
      canvas.drawLine(a, spoke, paint..strokeWidth = AhStroke.thin);
      paint.strokeWidth = AhStroke.regular;
    }
  }

  @override
  bool shouldRepaint(_LinksPainter old) => old.progress != progress || old.points != points;
}
