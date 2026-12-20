import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/photo.dart';
import 'checkin.dart';
import 'afterstory.dart';
import 'shell.dart';

class QuestsTab extends StatelessWidget {
  const QuestsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final run = store.quest;
    final s = store.squad;
    if (run == null || s == null) {
      return TabPage(title: 'Live quests', children: [
        const SizedBox(height: AhSpace.xl),
        AhEmptyState(
          icon: Icons.flag_rounded,
          title: 'Quests need a squad',
          message: 'Collaborative quests unlock when you join a squad at an event. Nobody quests alone.',
          actionLabel: 'Find an event',
          onAction: () async => shellKey.currentState?.select(Tabs.discover),
        ),
      ]);
    }
    final q = run.quest;
    return TabPage(
      title: q.title,
      subtitle: '${s.event.title} · with ${s.name}',
      children: [
        Arrive(
          child: AhCard(
            highlighted: run.finished,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.blurb, style: AhText.body),
              const SizedBox(height: AhSpace.sm),
              ScoreBar(
                  label: 'Squad progress', value: run.progress, valueText: '${run.completedBy.length}/${q.steps.length}'),
              const SizedBox(height: AhSpace.xs),
              Wrap(spacing: 6, runSpacing: 6, children: [
                AhPill('+${q.xp} XP each', icon: Icons.bolt_rounded, tone: PillTone.lime),
                AhPill(Achievements.byId(q.achievementId).title, icon: Icons.emoji_events_rounded),
                AhPill(q.collectible, icon: Icons.style_rounded, tone: PillTone.cyan),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: AhSpace.lg),
        for (final (i, step) in q.steps.indexed) ...[
          Arrive(index: i + 1, child: _StepCard(step: step, index: i)),
          const SizedBox(height: AhSpace.sm),
        ],
        if (run.finished) ...[
          const SizedBox(height: AhSpace.sm),
          AhButton(
            label: 'Wrap the night',
            icon: Icons.nights_stay_rounded,
            onPressed: () async => Navigator.of(context).push(comicRoute(const AfterstoryScreen())),
          ),
        ],
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  final QuestStep step;
  final int index;
  const _StepCard({required this.step, required this.index});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final run = store.quest!;
    final done = run.isDone(step.id);
    // Steps open in order, so the squad moves through the venue together.
    final open = !done && (index == 0 || run.isDone(run.quest.steps[index - 1].id));
    final by = run.completedBy[step.id];
    return AnimatedOpacity(
      duration: AhMotion.of(context, AhMotion.medium),
      opacity: done || open ? 1 : 0.55,
      child: AhCard(
        color: done ? AhColors.limeSoft : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done ? AhColors.lime : AhColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: AhColors.ink, width: AhStroke.regular),
              ),
              child: done
                  ? const Icon(Icons.check_rounded, size: 20)
                  : Text('${index + 1}', style: AhText.heading.copyWith(fontSize: 18)),
            ),
            const SizedBox(width: AhSpace.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(step.title, style: AhText.heading.copyWith(fontSize: 19)),
                Text(step.area ?? '', style: AhText.caption),
              ]),
            ),
            if (step.kind == QuestStepKind.withSomeoneNew || step.kind == QuestStepKind.recruit)
              Transform.rotate(angle: -0.04, child: const AhPill('NEW PEOPLE', tone: PillTone.cyan)),
          ]),
          const SizedBox(height: AhSpace.xs),
          Text(step.hint, style: AhText.secondary),
          if (done && by != null) ...[
            const SizedBox(height: AhSpace.xs),
            Text('Done by ${by == store.me.id ? 'you' : store.who(by).firstName} · counts for the whole squad',
                style: AhText.caption),
          ],
          if (open) ...[
            const SizedBox(height: AhSpace.sm),
            _StepAction(step: step),
          ],
        ]),
      ),
    );
  }
}

class _StepAction extends StatefulWidget {
  final QuestStep step;
  const _StepAction({required this.step});

  @override
  State<_StepAction> createState() => _StepActionState();
}

class _StepActionState extends State<_StepAction> {
  int? _wrong;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.squad!;
    switch (widget.step.kind) {
      case QuestStepKind.meetup:
        if (!s.arrived.contains(store.me.id)) {
          return AhButton(
              label: 'Scan in at ${s.meetupPoint}',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: () async => Navigator.of(context).push(comicRoute(const CheckInScreen())));
        }
        return Text('Waiting for the squad: ${s.arrived.length}/${s.members.length} here…', style: AhText.bodyStrong);
      case QuestStepKind.withSomeoneNew:
        final people = store.newPeople;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Pick a squadmate you met today:', style: AhText.caption),
          const SizedBox(height: 6),
          Wrap(spacing: AhSpace.xs, runSpacing: AhSpace.xs, children: [
            for (final p in people)
              ActionChip(
                avatar: Avatar(p, size: 24),
                label: Text(p.firstName),
                onPressed: () => store.discoWith(p.id),
              ),
          ]),
        ]);
      case QuestStepKind.quiz:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.step.question!, style: AhText.bodyStrong),
          const SizedBox(height: 6),
          for (final (i, o) in widget.step.options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: AhButton(
                label: o,
                compact: true,
                variant: _wrong == i ? AhButtonVariant.danger : AhButtonVariant.ghost,
                onPressed: () async {
                  if (!store.answerQuiz(i)) setState(() => _wrong = i);
                },
              ),
            ),
          if (_wrong != null) Text('Not quite. Ask the squad!', style: AhText.caption),
        ]);
      case QuestStepKind.photo:
        return AhButton(
            label: 'Snap the squad portrait',
            icon: Icons.photo_camera_rounded,
            onPressed: () async {
              final photo = await takePhoto();
              if (photo != null) await store.snapMural(photo: photo);
            });
      case QuestStepKind.recruit:
        final pool = store.recruitable;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Solo attendees nearby who\'d like company:', style: AhText.caption),
          const SizedBox(height: 6),
          for (final c in pool.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: AhCard(
                padding: const EdgeInsets.all(AhSpace.xs),
                onTap: () => store.recruit(c.other.id),
                child: Row(children: [
                  Avatar(c.other, size: 34),
                  const SizedBox(width: AhSpace.xs),
                  Expanded(child: Text('${c.other.firstName} · ${c.other.energy.label}', style: AhText.bodyStrong)),
                  const Icon(Icons.person_add_alt_1_rounded),
                ]),
              ),
            ),
        ]);
    }
  }
}
