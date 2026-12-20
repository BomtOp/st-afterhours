import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'event.dart';

/// Hinge-inspired personalized swipe-based event discovery with adaptive
/// recommendation learning and instant attendee + squad matching on right swipe.
class SwipeDiscoveryScreen extends StatefulWidget {
  const SwipeDiscoveryScreen({super.key});

  @override
  State<SwipeDiscoveryScreen> createState() => _SwipeDiscoveryScreenState();
}

class _SwipeDiscoveryScreenState extends State<SwipeDiscoveryScreen> {
  String _mood = 'Social';
  int? _maxBudget; // null = Any, 0 = Free, 300, 600
  final Set<String> _seen = {};
  final Set<String> _liked = {};
  final Set<String> _saved = {};
  final Map<String, double> _categoryWeights = {};
  final Map<String, double> _tagWeights = {};
  double _dragX = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Saved-for-later events come back from the server on every device.
    final log = StoreScope.read(context).swipeLog;
    _saved.addAll([for (final e in log.entries) if (e.value == 'save') e.key]);
  }

  static const _moods = ['Social', 'Chill', 'Spontaneous', 'Creative', 'High Energy'];
  static const _budgets = <(String, int?)>[('Any ₹', null), ('Free', 0), ('≤ ₹300', 300), ('≤ ₹600', 600)];

  /// Re-rank remaining events using the engine's base score + adaptive swipe weights + mood/budget.
  List<({EventPick pick, double adaptedScore, String? boostReason})> _buildDeck(AppStore store) {
    final base = store.picks;
    final out = <({EventPick pick, double adaptedScore, String? boostReason})>[];
    for (final p in base) {
      if (_seen.contains(p.event.id)) continue;
      final past = store.swipeLog[p.event.id];
      if (past == 'left' || past == 'right') continue;
      if (_maxBudget != null && p.event.price > _maxBudget!) continue;

      var delta = 0.0;
      String? boost;
      final catW = _categoryWeights[p.event.category.name] ?? 0;
      delta += catW;
      if (catW > 0.01) boost = 'Boosted from your ${p.event.category.name} likes';

      for (final tag in p.event.tags) {
        final tw = _tagWeights[tag] ?? 0;
        delta += tw;
        if (boost == null && tw > 0.01) boost = 'Adapted for your #$tag interest';
      }

      // Mood alignment
      if (_mood == 'Chill' && p.event.category == EventCategory.culture) delta += 0.06;
      if (_mood == 'High Energy' && p.event.category == EventCategory.music) delta += 0.08;
      if (_mood == 'Creative' && (p.event.category == EventCategory.tech || p.event.category == EventCategory.culture)) {
        delta += 0.07;
      }

      out.add((
        pick: p,
        adaptedScore: (p.score + delta).clamp(0.15, 0.99),
        boostReason: boost,
      ));
    }
    out.sort((a, b) => b.adaptedScore.compareTo(a.adaptedScore));
    return out;
  }

  void _learnFrom(Event e, {required bool liked}) {
    final step = liked ? 0.08 : -0.06;
    _categoryWeights[e.category.name] = ((_categoryWeights[e.category.name] ?? 0) + step).clamp(-0.25, 0.25);
    for (final tag in e.tags) {
      _tagWeights[tag] = ((_tagWeights[tag] ?? 0) + (step * 0.6)).clamp(-0.15, 0.15);
    }
  }

  void _swipeLeft(Event e) {
    StoreScope.read(context).recordSwipe(e.id, 'left');
    setState(() {
      _seen.add(e.id);
      _learnFrom(e, liked: false);
      _dragX = 0;
    });
  }

  void _saveForLater(Event e) {
    StoreScope.read(context).recordSwipe(e.id, 'save');
    setState(() {
      _saved.add(e.id);
      _learnFrom(e, liked: true);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "${e.title}" for later ★')),
    );
  }

  void _swipeRight(Event e, AppStore store) {
    store.recordSwipe(e.id, 'right');
    setState(() {
      _seen.add(e.id);
      _liked.add(e.id);
      _learnFrom(e, liked: true);
      _dragX = 0;
    });
    _showMatchSheet(e, store);
  }

  void _showMatchSheet(Event e, AppStore store) {
    final ranked = [
      for (final s in store.engine.students.values)
        if (s.id != store.me.id) store.engine.compatibility(store.me, s),
    ]..sort((a, b) => b.score.compareTo(a.score));
    final people = ranked.take(3).toList();
    final proposal = store.proposeSquad(e);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AhColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.md, AhSpace.page, AhSpace.lg),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AhPill('INTERESTED · SOCIAL MATCHES FOUND', tone: PillTone.lime),
            const SizedBox(height: AhSpace.xs),
            ComicTitle(e.title, style: AhText.title),
            Text('Here are like-minded attendees & a compatible squad ready to go with you.', style: AhText.secondary),
            const SizedBox(height: AhSpace.md),
            const SectionHeader('Compatible attendees'),
            const SizedBox(height: AhSpace.xs),
            for (final m in people) ...[
              AhCard(
                padding: const EdgeInsets.symmetric(horizontal: AhSpace.sm, vertical: AhSpace.xs),
                child: Row(children: [
                  ToyAvatar(look: Avatar.lookFor(m.other), size: 40),
                  const SizedBox(width: AhSpace.xs),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.other.name, style: AhText.bodyStrong),
                      Text('${(m.score * 100).round()}% match · ${m.other.energy.label}', style: AhText.caption),
                    ]),
                  ),
                  AhButton(
                    label: 'Wave 👋',
                    compact: true,
                    expand: false,
                    variant: AhButtonVariant.secondary,
                    onPressed: () async {
                      store.wave(m.other.id);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Sent anonymous wave to ${m.other.firstName}!')),
                        );
                      }
                    },
                  ),
                ]),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: AhSpace.sm),
            const SectionHeader('Recommended small squad'),
            const SizedBox(height: AhSpace.xs),
            AhCard(
              color: AhColors.cyanSoft,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${proposal.members.length} compatible students · ${(proposal.cohesion * 100).round()}% cohesion',
                    style: AhText.bodyStrong),
                const SizedBox(height: 2),
                Text(proposal.members.map((m) => m.firstName).join(', '), style: AhText.caption),
              ]),
            ),
            const SizedBox(height: AhSpace.md),
            Row(children: [
              Expanded(
                child: AhButton(
                  label: 'Open event & squad',
                  compact: true,
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    store.viewEvent(e.id);
                    if (mounted) {
                      await Navigator.of(context).push(comicRoute(EventScreen(eventId: e.id)));
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              AhButton(
                label: 'Keep swiping',
                compact: true,
                expand: false,
                variant: AhButtonVariant.secondary,
                onPressed: () async => Navigator.of(ctx).pop(),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  void _openSaved(AppStore store) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AhColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.md, AhSpace.page, AhSpace.lg),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            ComicTitle('Saved for later', style: AhText.title),
            const SizedBox(height: AhSpace.sm),
            if (_saved.isEmpty)
              Text('Tap ★ Save on any event card to bookmark it here.', style: AhText.secondary)
            else
              for (final id in _saved) ...[
                AhCard(
                  onTap: () {
                    Navigator.of(ctx).pop();
                    store.viewEvent(id);
                    Navigator.of(context).push(comicRoute(EventScreen(eventId: id)));
                  },
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(store.event(id).title, style: AhText.bodyStrong),
                        Text(store.event(id).venue, style: AhText.caption),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                ),
                const SizedBox(height: 6),
              ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final deck = _buildDeck(store);

    return PageScaffold(
      title: 'Swipe Nights',
      child: Column(children: [
        // Mood & Budget filter strip
        SizedBox(
          height: 36,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AhSpace.page),
            scrollDirection: Axis.horizontal,
            children: [
              GestureDetector(
                onTap: () => _openSaved(store),
                child: AhPill('★ Saved (${_saved.length})', tone: PillTone.lime),
              ),
              const SizedBox(width: 6),
              for (final m in _moods) ...[
                GestureDetector(
                  onTap: () => setState(() => _mood = m),
                  child: AhPill(m, tone: _mood == m ? PillTone.lime : PillTone.neutral),
                ),
                const SizedBox(width: 6),
              ],
              for (final (label, val) in _budgets) ...[
                GestureDetector(
                  onTap: () => setState(() => _maxBudget = val),
                  child: AhPill(label, tone: _maxBudget == val ? PillTone.lime : PillTone.neutral),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: AhSpace.sm),

        // Main Swipeable Card Deck
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AhSpace.page),
            child: deck.isEmpty
                ? Center(
                    child: AhCard(
                      color: AhColors.limeSoft,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        ComicTitle('All caught up!', style: AhText.title),
                        const SizedBox(height: AhSpace.xs),
                        Text(
                          'You liked ${_liked.length} event(s) and saved ${_saved.length}. Your recommendations are tuned to your vibe!',
                          textAlign: TextAlign.center,
                          style: AhText.body,
                        ),
                        const SizedBox(height: AhSpace.md),
                        AhButton(
                          label: 'Reset swipe deck',
                          compact: true,
                          onPressed: () async => setState(() {
                            _seen.clear();
                            _maxBudget = null;
                          }),
                        ),
                      ]),
                    ),
                  )
                : _SwipeCard(
                    entry: deck.first,
                    dragX: _dragX,
                    onDragUpdate: (dx) => setState(() => _dragX += dx),
                    onDragEnd: () {
                      final top = deck.first.pick.event;
                      if (_dragX > 90) {
                        _swipeRight(top, store);
                      } else if (_dragX < -90) {
                        _swipeLeft(top);
                      } else {
                        setState(() => _dragX = 0);
                      }
                    },
                  ),
          ),
        ),

        // Hinge-style Action Buttons (Skip / Save / Interested)
        if (deck.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.sm, AhSpace.page, AhSpace.lg),
            child: Row(children: [
              Expanded(
                child: AhButton(
                  label: 'Skip',
                  compact: true,
                  variant: AhButtonVariant.secondary,
                  icon: Icons.close_rounded,
                  onPressed: () async => _swipeLeft(deck.first.pick.event),
                ),
              ),
              const SizedBox(width: 8),
              AhButton(
                label: 'Save',
                compact: true,
                expand: false,
                variant: AhButtonVariant.secondary,
                icon: Icons.star_border_rounded,
                onPressed: () async => _saveForLater(deck.first.pick.event),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AhButton(
                  label: 'Interested',
                  compact: true,
                  icon: Icons.favorite_rounded,
                  onPressed: () async => _swipeRight(deck.first.pick.event, store),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _SwipeCard extends StatelessWidget {
  final ({EventPick pick, double adaptedScore, String? boostReason}) entry;
  final double dragX;
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;

  const _SwipeCard({
    required this.entry,
    required this.dragX,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  @override
  Widget build(BuildContext context) {
    final e = entry.pick.event;
    final pct = (entry.adaptedScore * 100).round();
    final angle = (dragX / 1200).clamp(-0.18, 0.18);

    return GestureDetector(
      onHorizontalDragUpdate: (d) => onDragUpdate(d.delta.dx),
      onHorizontalDragEnd: (_) => onDragEnd(),
      child: Transform.translate(
        offset: Offset(dragX, 0),
        child: Transform.rotate(
          angle: angle,
          child: AhCard(
            highlighted: true,
            padding: const EdgeInsets.all(AhSpace.md),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  AhPill('$pct% MATCH', tone: PillTone.lime),
                  const SizedBox(width: 6),
                  AhPill(e.price == 0 ? 'FREE' : '₹${e.price}', tone: PillTone.neutral),
                  const Spacer(),
                  if (dragX > 35)
                    const AhPill('INTERESTED ♥', tone: PillTone.lime)
                  else if (dragX < -35)
                    const AhPill('SKIP ✕', tone: PillTone.neutral),
                ]),
                const SizedBox(height: AhSpace.sm),
                ComicTitle(e.title, style: AhText.displayM),
                Text('${e.venue} · ${e.category.name.toUpperCase()}', style: AhText.caption),
                if (entry.boostReason != null) ...[
                  const SizedBox(height: AhSpace.xs),
                  AhPill('✨ ${entry.boostReason!}', tone: PillTone.lime),
                ],
                const SizedBox(height: AhSpace.md),
                // Hinge-style Prompt 1
                _PromptBox(
                  prompt: 'THE VIBE IN ONE LINE',
                  answer: e.description,
                  color: AhColors.limeSoft,
                ),
                const SizedBox(height: AhSpace.sm),
                // Hinge-style Prompt 2
                _PromptBox(
                  prompt: 'WHY THIS FITS YOUR NIGHT',
                  answer: entry.pick.reasons.isNotEmpty
                      ? entry.pick.reasons.take(2).map((r) => '• ${r.text}').join('\n')
                      : '• Matches your social energy and campus availability',
                  color: AhColors.cyanSoft,
                ),
                if (e.activities.isNotEmpty) ...[
                  const SizedBox(height: AhSpace.sm),
                  Text('ACTIVITIES INSIDE', style: AhText.overline),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final a in e.activities) AhPill('${a.name} · ${a.area}', tone: PillTone.neutral),
                  ]),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _PromptBox extends StatelessWidget {
  final String prompt;
  final String answer;
  final Color color;
  const _PromptBox({required this.prompt, required this.answer, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AhSpace.sm),
        decoration: BoxDecoration(
          color: color,
          borderRadius: AhRadius.mdAll,
          border: Border.all(color: AhColors.ink, width: 1.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(prompt, style: AhText.overline),
          const SizedBox(height: 4),
          Text(answer, style: AhText.body),
        ]),
      );
}
