import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'forming.dart';
import 'shell.dart';

class EventScreen extends StatefulWidget {
  final String eventId;
  const EventScreen({super.key, required this.eventId});

  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen> {
  bool _soloOnly = true;
  final _peopleKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final e = store.event(widget.eventId);
    final pick = store.engine.recommendEvents(store.me, candidates: [e]).first;
    final people = store.engine.findMyPeople(store.me, e, soloOnly: _soloOnly);
    final showPeople = store.viewedPeopleFor.contains(e.id);
    final inSquad = store.squad?.event.id == e.id;
    final quest = store.questFor(e.id);

    return PageScaffold(
      title: e.title,
      bottom: inSquad
          ? AhButton(
              label: 'Go to my squad',
              icon: Icons.groups_rounded,
              onPressed: () async {
                Navigator.of(context).popUntil((r) => r.isFirst);
                shellKey.currentState?.select(Tabs.squad);
              })
          : !showPeople
              ? AhButton(
                  label: 'Find my people',
                  icon: Icons.person_search_rounded,
                  onPressed: () async {
                    store.viewPeople(e.id);
                    await Future<void>.delayed(const Duration(milliseconds: 60));
                    final ctx = _peopleKey.currentContext;
                    if (ctx != null && ctx.mounted) {
                      await Scrollable.ensureVisible(ctx,
                          duration: AhMotion.of(context, AhMotion.slow), curve: AhMotion.emphasized);
                    }
                  })
              : AhButton(
                  label: 'Solo to squad',
                  icon: Icons.auto_awesome_rounded,
                  variant: AhButtonVariant.secondary,
                  onPressed: people.isEmpty && store.engine.findMyPeople(store.me, e, soloOnly: true).isEmpty
                      ? null
                      : () async => Navigator.of(context).push(comicRoute(SquadFormingScreen(eventId: e.id))),
                ),
      child: ListView(padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl), children: [
        Arrive(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(fmtDate(e.startsAt), style: AhText.bodyStrong),
                Text('${e.venue} · ${fmtPrice(e.price)}', style: AhText.secondary),
                const SizedBox(height: AhSpace.xs),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final t in e.tags)
                    AhPill(store.interestLabel(t), tone: store.me.interests.contains(t) ? PillTone.lime : PillTone.neutral),
                ]),
              ]),
            ),
            ScoreRing(value: pick.score, label: 'match', size: 92),
          ]),
        ),
        const SizedBox(height: AhSpace.md),
        Arrive(index: 1, child: Text(e.description, style: AhText.body)),
        const SizedBox(height: AhSpace.md),
        Arrive(index: 2, child: ReasonsBubble(pick.reasons, max: 4)),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Vibe prediction'),
        const SizedBox(height: AhSpace.xs),
        Arrive(
          index: 3,
          child: AhCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              VibeBars(pick.vibe),
              const SizedBox(height: AhSpace.xs),
              Text('Read from the description, activities and the energy of who\'s going.', style: AhText.caption),
            ]),
          ),
        ),
        if (e.activities.isNotEmpty) ...[
          const SizedBox(height: AhSpace.lg),
          const SectionHeader('Inside the event'),
          const SizedBox(height: AhSpace.xs),
          Wrap(spacing: AhSpace.xs, runSpacing: AhSpace.xs, children: [
            for (final a in e.activities) AhPill('${a.name} · ${a.area}', icon: Icons.place_rounded),
          ]),
        ],
        if (quest != null) ...[
          const SizedBox(height: AhSpace.md),
          AhCard(
            color: AhColors.pinkSoft,
            child: Row(children: [
              const Icon(Icons.flag_rounded, color: AhColors.ink),
              const SizedBox(width: AhSpace.sm),
              Expanded(
                child: Text('Live quest: ${quest.title}. Needs a squad of 3+.',
                    style: AhText.bodyStrong.copyWith(fontSize: 14.5)),
              ),
            ]),
          ),
        ],
        const SizedBox(height: AhSpace.lg),
        SizedBox(key: _peopleKey, height: 0),
        if (showPeople) ...[
          Row(children: [
            const Expanded(child: SectionHeader('Find my people')),
            _Toggle(
                label: 'Solo only',
                value: _soloOnly,
                onChanged: (v) => setState(() => _soloOnly = v)),
          ]),
          const SizedBox(height: AhSpace.xs),
          Text(
              'Ranked by compatibility. Profiles stay anonymous until you both wave. Tap the hand to signal interest.',
              style: AhText.secondary),
          if ((store.incoming[e.id] ?? 0) > 0) ...[
            const SizedBox(height: AhSpace.sm),
            AhCard(
              color: AhColors.pinkSoft,
              child: Row(children: [
                const Icon(Icons.waving_hand_rounded, color: AhColors.ink),
                const SizedBox(width: AhSpace.sm),
                Expanded(
                  child: Text(
                      '${store.incoming[e.id]} ${store.incoming[e.id] == 1 ? 'person has' : 'people have'} waved at you. Wave back and, if it was them, you\'ll both see who.',
                      style: AhText.bodyStrong.copyWith(fontSize: 14.5)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: AhSpace.sm),
          if (people.isEmpty)
            const AhEmptyState(icon: Icons.person_off_rounded, title: 'No one here yet', message: 'Check back closer to the day.')
          else
            for (final (i, c) in people.indexed) ...[
              Arrive(index: i, child: PersonCard(c, event: e)),
              const SizedBox(height: AhSpace.sm),
            ],
        ],
      ]),
    );
  }
}

class _Toggle extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Toggle({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        button: true,
        child: GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: AhMotion.of(context, AhMotion.fast),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: value ? AhColors.lime : AhColors.card,
              borderRadius: AhRadius.pillAll,
              border: Border.all(color: AhColors.ink, width: AhStroke.thin),
              boxShadow: AhShadows.small,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(value ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, size: 16),
              const SizedBox(width: 4),
              Text(label, style: AhText.caption.copyWith(color: AhColors.ink)),
            ]),
          ),
        ),
      );
}

/// One compatible attendee: score, reasons, shared interests, anonymous wave.
class PersonCard extends StatelessWidget {
  final Compatibility c;
  final Event? event;
  final bool anonymous;
  const PersonCard(this.c, {super.key, this.event, this.anonymous = true});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = c.other;
    final isSolo = store.engine.attendance
        .any((a) => a.studentId == s.id && a.eventId == event?.id && a.solo && a.lookingForCompany);
    final revealed = !anonymous || store.revealed(s.id) || store.graph.friendsOf(store.me.id).contains(s.id);
    final waved = store.waved.contains(s.id);
    return AhCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(s, size: 50, hidden: !revealed),
          const SizedBox(width: AhSpace.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(revealed ? s.name : 'Someone compatible', style: AhText.heading.copyWith(fontSize: 19)),
              Text(revealed ? '${s.course} · Year ${s.year}' : '${s.energy.label} · Year ${s.year}',
                  style: AhText.caption),
            ]),
          ),
          ScoreRing(value: c.score, label: '', size: 54, stroke: 5),
        ]),
        const SizedBox(height: AhSpace.xs),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (isSolo) const AhPill('Solo · wants company', icon: Icons.waving_hand_rounded, tone: PillTone.cyan),
          for (final i in c.sharedInterests.take(3)) AhPill(store.interestLabel(i), tone: PillTone.lime),
        ]),
        const SizedBox(height: AhSpace.xs),
        for (final r in c.reasons.take(2))
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('• ${r.text}', style: AhText.secondary.copyWith(fontSize: 14)),
          ),
        const SizedBox(height: AhSpace.xs),
        Row(children: [
          if (revealed && waved)
            const Expanded(child: AhPill('Mutual wave! Identities revealed', icon: Icons.favorite_rounded, tone: PillTone.lime))
          else if (waved)
            Expanded(child: Text('Wave sent anonymously. You\'ll see each other if they wave back.', style: AhText.caption))
          else
            const Spacer(),
          if (!waved && anonymous)
            AhButton(
              label: 'Wave',
              icon: Icons.waving_hand_rounded,
              compact: true,
              expand: false,
              variant: AhButtonVariant.ghost,
              onPressed: () async => store.wave(s.id, eventId: event?.id),
            ),
        ]),
      ]),
    );
  }
}
