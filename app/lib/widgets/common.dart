import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';

/// Toy-character avatar with a stable look per person.
class Avatar extends StatelessWidget {
  final Student person;
  final double size;
  final bool ring;

  /// Anonymous: a mystery silhouette until identities are revealed.
  final bool hidden;
  const Avatar(this.person, {super.key, this.size = 44, this.ring = false, this.hidden = false});

  static ToyLook lookFor(Student p) => ToyLook.fromSeed(p.name);

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return Semantics(
        label: 'Anonymous attendee',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AhColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AhColors.ink, width: AhStroke.regular),
          ),
          child: Icon(Icons.question_mark_rounded, size: size * 0.5, color: AhColors.ink),
        ),
      );
    }
    return Semantics(label: person.name, child: ToyAvatar(look: lookFor(person), size: size, ring: ring));
  }
}

/// Overlapping row of avatars.
class AvatarStack extends StatelessWidget {
  final List<Student> people;
  final double size;
  final int max;
  const AvatarStack(this.people, {super.key, this.size = 32, this.max = 5});

  @override
  Widget build(BuildContext context) {
    final shown = people.take(max).toList();
    return SizedBox(
      height: size,
      width: shown.isEmpty ? 0 : size + (shown.length - 1) * size * 0.62,
      child: Stack(children: [
        for (var i = 0; i < shown.length; i++)
          Positioned(left: i * size * 0.62, child: Avatar(shown[i], size: size)),
      ]),
    );
  }
}

/// Standard pushed page: paper background, back button and title.
class PageScaffold extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? bottom;
  final List<Widget> actions;
  const PageScaffold({super.key, this.title, required this.child, this.bottom, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: AhColors.background,
      body: ComicPaper(
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AhSpace.xs, AhSpace.xs, AhSpace.xs, 0),
              child: SizedBox(
                height: 52,
                child: Row(children: [
                  if (canPop)
                    RoundIconButton(
                        icon: Icons.arrow_back_rounded, label: 'Back', onTap: () => Navigator.of(context).maybePop())
                  else
                    const SizedBox(width: AhSpace.sm),
                  const SizedBox(width: AhSpace.xxs),
                  if (title != null)
                    Expanded(
                        child: Text(title!.toUpperCase(),
                            style: AhText.title.copyWith(fontSize: 26), overflow: TextOverflow.ellipsis))
                  else
                    const Spacer(),
                  ...actions,
                ]),
              ),
            ),
            Expanded(child: child),
            if (bottom != null)
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                    AhSpace.page, AhSpace.sm, AhSpace.page, AhSpace.md + MediaQuery.paddingOf(context).bottom),
                decoration: const BoxDecoration(
                  color: AhColors.surface,
                  border: Border(top: BorderSide(color: AhColors.ink, width: AhStroke.regular)),
                ),
                child: bottom,
              ),
          ]),
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  const RoundIconButton(
      {super.key, required this.icon, required this.label, required this.onTap, this.color = AhColors.card});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: AhColors.ink, width: AhStroke.regular),
                  boxShadow: AhShadows.small,
                ),
                child: Icon(icon, color: AhColors.ink, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades and lifts a child in after [delay], per the arrival choreography.
class Arrive extends StatelessWidget {
  final Widget child;
  final int index;
  const Arrive({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final reduced = AhMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: reduced ? Duration.zero : AhMotion.medium + Duration(milliseconds: 70 * index),
      curve: Interval((index * 70) / (280 + 70 * index), 1, curve: AhMotion.standard),
      child: child,
      builder: (context, t, child) =>
          Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child)),
    );
  }
}

/// The six-beat demo story, shown on the home screen so judges always know
/// where they are.
class StoryStrip extends StatelessWidget {
  const StoryStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final done = store.beatsDone;
    return AhCard(
      color: AhColors.cardRaised,
      padding: const EdgeInsets.fromLTRB(AhSpace.md, AhSpace.sm, AhSpace.md, AhSpace.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('ONE STUDENT. ONE EVENT.', style: AhText.overline, overflow: TextOverflow.ellipsis)),
          Text('$done / 6', style: AhText.numberS),
        ]),
        const SizedBox(height: AhSpace.xs),
        Row(children: [
          for (final b in StoryBeat.values) ...[
            Expanded(
              child: Tooltip(
                message: '${b.title}: ${b.action}',
                child: AnimatedContainer(
                  duration: AhMotion.of(context, AhMotion.medium),
                  height: 12,
                  decoration: BoxDecoration(
                    color: b.index < done
                        ? AhColors.lime
                        : b.index == done
                            ? AhColors.cyanSoft
                            : AhColors.card,
                    borderRadius: AhRadius.pillAll,
                    border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                  ),
                ),
              ),
            ),
            if (b != StoryBeat.values.last) const SizedBox(width: 4),
          ],
        ]),
        const SizedBox(height: AhSpace.xs),
        Text(
          done >= 6 ? 'From attendee → to squad → to community.' : 'Next: ${StoryBeat.values[done].action.toLowerCase()}',
          style: AhText.caption,
        ),
      ]),
    );
  }
}

/// "Why" bubble: the engine's top reasons in plain words.
class ReasonsBubble extends StatelessWidget {
  final List<Reason> reasons;
  final int max;
  final BubbleTail tail;
  const ReasonsBubble(this.reasons, {super.key, this.max = 3, this.tail = BubbleTail.bottomLeft});

  @override
  Widget build(BuildContext context) {
    final shown = reasons.take(max).toList();
    return SpeechBubble(
      tail: tail,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final r in shown)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.only(top: 3, right: 6),
                child: Icon(Icons.bolt_rounded, size: 16, color: AhColors.limeInk),
              ),
              Expanded(child: Text(r.text, style: AhText.body.copyWith(fontSize: 15))),
            ]),
          ),
      ]),
    );
  }
}

const vibeLabels = {
  Vibe.chill: 'Chill',
  Vibe.social: 'Social',
  Vibe.competitive: 'Competitive',
  Vibe.creative: 'Creative',
  Vibe.highEnergy: 'High energy',
};

const vibeColors = {
  Vibe.chill: AhColors.cyan,
  Vibe.social: AhColors.pink,
  Vibe.competitive: AhColors.orange,
  Vibe.creative: AhColors.purple,
  Vibe.highEnergy: AhColors.lime,
};

class VibeBars extends StatelessWidget {
  final Map<Vibe, double> vibe;
  const VibeBars(this.vibe, {super.key});

  @override
  Widget build(BuildContext context) {
    final sorted = vibe.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.first.value;
    return Column(children: [
      for (final e in sorted)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(width: 96, child: Text(vibeLabels[e.key]!, style: AhText.caption)),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: e.value / top),
                duration: AhMotion.of(context, AhMotion.reveal),
                curve: AhMotion.emphasized,
                builder: (context, t, _) => Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: AhColors.card,
                    borderRadius: AhRadius.pillAll,
                    border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                  ),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: t.clamp(0.04, 1.0),
                    child: Container(
                      decoration: BoxDecoration(color: vibeColors[e.key], borderRadius: AhRadius.pillAll),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AhSpace.xs),
            SizedBox(
                width: 36,
                child: Text('${(e.value * 100).round()}%', style: AhText.numberS, textAlign: TextAlign.right)),
          ]),
        ),
    ]);
  }
}

String fmtDate(DateTime d) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]} · $h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

String fmtPrice(int p) => p == 0 ? 'Free' : '₹$p';

/// Shows any pending celebration as a burst overlay. Put one high in the
/// tree; it listens to the store.
class CelebrationHost extends StatefulWidget {
  final Widget child;
  const CelebrationHost({super.key, required this.child});

  @override
  State<CelebrationHost> createState() => _CelebrationHostState();
}

class _CelebrationHostState extends State<CelebrationHost> {
  Celebration? _current;
  AppStore? _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = StoreScope.of(context);
    if (_store != s) {
      _store?.removeListener(_check);
      _store = s..addListener(_check);
    }
    _check();
  }

  @override
  void dispose() {
    _store?.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (_current != null || !(_store?.hasCelebration ?? false)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _current != null) return;
      final c = _store!.takeCelebration();
      if (c == null) return;
      setState(() => _current = c);
      Future.delayed(const Duration(milliseconds: 2400), () {
        if (mounted) setState(() => _current = null);
        _check();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _current;
    return Stack(children: [
      widget.child,
      if (c != null)
        Positioned.fill(
          child: GestureDetector(
            onTap: () => setState(() => _current = null),
            child: ColoredBox(
              color: AhColors.ink.withValues(alpha: 0.35),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ComicBurst(c.word, size: 240, color: c.word.startsWith('QUEST') ? AhColors.pink : AhColors.lime),
                  const SizedBox(height: AhSpace.md),
                  AhCard(
                    child: Column(children: [
                      Text(c.title, style: AhText.heading, textAlign: TextAlign.center),
                      const SizedBox(height: 4),
                      Text(c.detail, style: AhText.secondary, textAlign: TextAlign.center),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}
