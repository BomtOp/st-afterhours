import 'dart:math' as math;

import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'checkin.dart';
import 'copilot.dart';
import 'shell.dart';

class SquadTab extends StatelessWidget {
  const SquadTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.squad;
    if (s == null) {
      return TabPage(title: 'Your squad', children: [
        const SizedBox(height: AhSpace.xl),
        AhEmptyState(
          icon: Icons.groups_rounded,
          title: 'No squad yet',
          message: 'Pick an event, find your people, and we\'ll build a squad of solo attendees who fit.',
          actionLabel: 'Find an event',
          onAction: () async => shellKey.currentState?.select(Tabs.discover),
        ),
      ]);
    }
    final others = s.others(store.me.id);
    return TabPage(
      title: s.name,
      subtitle: '${s.event.title} · ${fmtDate(s.event.startsAt)}',
      children: [
        Arrive(
          child: AhCard(
            child: Row(children: [
              AvatarStack(s.members, size: 40),
              const SizedBox(width: AhSpace.sm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${s.members.length} members, all came solo', style: AhText.bodyStrong),
                  Text('Shared: ${s.sharedInterests.take(3).join(', ')}', style: AhText.caption),
                ]),
              ),
              ScoreRing(value: s.cohesion, label: '', size: 54, stroke: 5),
            ]),
          ),
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Social copilot'),
        const SizedBox(height: AhSpace.sm),
        Arrive(index: 1, child: _CopilotCard(squad: s)),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Meetup & squad radar'),
        const SizedBox(height: AhSpace.sm),
        Arrive(index: 2, child: _RadarCard(squad: s)),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Squad chat'),
        const SizedBox(height: AhSpace.sm),
        Arrive(index: 3, child: _Chat(squad: s)),
        const SizedBox(height: AhSpace.lg),
        AhButton(
          label: store.quest?.finished ?? false ? 'See the afterstory' : 'Open the quest',
          icon: Icons.flag_rounded,
          variant: AhButtonVariant.secondary,
          onPressed: () async => shellKey.currentState?.select(Tabs.quests),
        ),
        if (others.isEmpty) const SizedBox.shrink(),
      ],
    );
  }
}

class _CopilotCard extends StatefulWidget {
  final Squad squad;
  const _CopilotCard({required this.squad});

  @override
  State<_CopilotCard> createState() => _CopilotCardState();
}

class _CopilotCardState extends State<_CopilotCard> {
  int _who = 0;
  int _which = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final others = widget.squad.others(store.me.id);
    final other = others[_who.clamp(0, others.length - 1)];
    final ideas = store.icebreakersFor(other);
    final idea = ideas[_which % ideas.length];
    return AhCard(
      color: AhColors.cyanSoft,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.auto_awesome_rounded, color: AhColors.ink),
          const SizedBox(width: AhSpace.xs),
          Expanded(child: Text(store.icebreakersFromClaude ? 'ICEBREAKERS · WRITTEN BY CLAUDE' : 'ICEBREAKERS', style: AhText.overline)),
          Text('${_which % ideas.length + 1}/${ideas.length}', style: AhText.caption),
        ]),
        const SizedBox(height: AhSpace.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (i, m) in others.indexed)
              Padding(
                padding: const EdgeInsets.only(right: AhSpace.xs),
                child: GestureDetector(
                  onTap: () => setState(() {
                    _who = i;
                    _which = 0;
                  }),
                  child: AnimatedContainer(
                    duration: AhMotion.of(context, AhMotion.fast),
                    padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                    decoration: BoxDecoration(
                      color: i == _who ? AhColors.lime : AhColors.card,
                      borderRadius: AhRadius.pillAll,
                      border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                    ),
                    child: Row(children: [
                      Avatar(m, size: 26),
                      const SizedBox(width: 6),
                      Text(m.firstName, style: AhText.caption.copyWith(color: AhColors.ink)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: AhSpace.sm),
        AnimatedSwitcher(
          duration: AhMotion.of(context, AhMotion.medium),
          child: SpeechBubble(
            key: ValueKey('$_who-$_which'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(idea.context, style: AhText.secondary),
              const SizedBox(height: 4),
              Text('Ask ${other.firstName}: “${idea.ask}”', style: AhText.bodyStrong),
            ]),
          ),
        ),
        const SizedBox(height: AhSpace.xs),
        Row(children: [
          Expanded(
            child: AhButton(
              label: 'Another',
              icon: Icons.refresh_rounded,
              compact: true,
              variant: AhButtonVariant.ghost,
              onPressed: () async => setState(() => _which++),
            ),
          ),
          const SizedBox(width: AhSpace.xs),
          Expanded(
            child: AhButton(
              label: 'Send',
              icon: Icons.send_rounded,
              compact: true,
              onPressed: () async => store.sendChat('@${other.firstName} ${idea.ask}'),
            ),
          ),
        ]),
        const SizedBox(height: AhSpace.xs),
        AhButton(
          label: 'Ask the copilot',
          icon: Icons.chat_bubble_rounded,
          compact: true,
          variant: AhButtonVariant.secondary,
          onPressed: () async => Navigator.of(context).push(comicRoute(const CopilotScreen())),
        ),
      ]),
    );
  }

}

class _RadarCard extends StatelessWidget {
  final Squad squad;
  const _RadarCard({required this.squad});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = squad;
    final meIn = s.arrived.contains(store.me.id);
    final sharing = s.sharingLocation.contains(store.me.id);
    final mt = s.meetupAt;
    return AhCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.place_rounded, color: AhColors.ink),
          const SizedBox(width: AhSpace.xs),
          Expanded(
            child: Text('${s.meetupPoint} · ${mt.hour % 12}:${mt.minute.toString().padLeft(2, '0')} PM',
                style: AhText.bodyStrong),
          ),
          AhPill('${s.arrived.length}/${s.members.length} here',
              tone: s.arrived.length == s.members.length ? PillTone.lime : PillTone.neutral),
        ]),
        const SizedBox(height: AhSpace.sm),
        SizedBox(height: 170, child: _Radar(squad: s)),
        const SizedBox(height: AhSpace.sm),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final m in s.members)
            AhPill(
              m.id == store.me.id ? 'You' : m.firstName,
              icon: s.arrived.contains(m.id) ? Icons.check_circle_rounded : Icons.directions_walk_rounded,
              tone: s.arrived.contains(m.id) ? PillTone.lime : PillTone.neutral,
            ),
        ]),
        const SizedBox(height: AhSpace.sm),
        Row(children: [
          Expanded(
            child: AhButton(
              label: meIn ? 'Show squad QR' : 'Scan to check in',
              icon: meIn ? Icons.qr_code_2_rounded : Icons.qr_code_scanner_rounded,
              compact: true,
              onPressed: () async => meIn
                  ? showSquadCode(context, s)
                  : Navigator.of(context).push(comicRoute(const CheckInScreen())),
            ),
          ),
          const SizedBox(width: AhSpace.xs),
          Expanded(
            child: AhButton(
              label: sharing ? 'Stop sharing' : 'Share location',
              icon: sharing ? Icons.location_off_rounded : Icons.my_location_rounded,
              compact: true,
              variant: AhButtonVariant.ghost,
              onPressed: () async => store.toggleLocationShare(),
            ),
          ),
        ]),
        const SizedBox(height: AhSpace.xs),
        Text('Location is shared only with this squad, only while you opt in, and ends when the event does.',
            style: AhText.caption),
      ]),
    );
  }
}

class _Radar extends StatelessWidget {
  final Squad squad;
  const _Radar({required this.squad});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return LayoutBuilder(builder: (context, box) {
      final c = Offset(box.maxWidth / 2, box.maxHeight / 2);
      final r = box.maxHeight / 2 - 8;
      return Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _RadarPainter())),
        Positioned(
          left: c.dx - 18,
          top: c.dy - 18,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AhColors.lime,
              shape: BoxShape.circle,
              border: Border.all(color: AhColors.ink, width: AhStroke.regular),
            ),
            child: const Icon(Icons.flag_rounded, size: 18),
          ),
        ),
        for (final (i, m) in squad.members.indexed)
          if (squad.sharingLocation.contains(m.id))
            AnimatedPositioned(
              duration: AhMotion.of(context, AhMotion.slow),
              curve: AhMotion.bouncy,
              left: c.dx - 16 + (squad.arrived.contains(m.id) ? 0.38 : 0.9) * r * math.cos(i * 1.3 + 0.4),
              top: c.dy - 16 + (squad.arrived.contains(m.id) ? 0.38 : 0.9) * r * math.sin(i * 1.3 + 0.4),
              child: Avatar(m, size: 32, ring: m.id == store.me.id),
            ),
      ]);
    });
  }
}

class _RadarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.height / 2 - 4;
    canvas.drawCircle(c, r, Paint()..color = AhColors.cyanSoft);
    final p = Paint()
      ..color = AhColors.ink.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = AhStroke.thin;
    for (final f in [0.33, 0.66, 1.0]) {
      canvas.drawCircle(c, r * f, p);
    }
    canvas.drawCircle(c, r, p..color = AhColors.ink..strokeWidth = AhStroke.regular);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Chat extends StatefulWidget {
  final Squad squad;
  const _Chat({required this.squad});

  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  final _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final lines = widget.squad.chat;
    return AhCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final l in lines.skip(math.max(0, lines.length - 8)))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: l.fromId == store.me.id ? MainAxisAlignment.end : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (l.copilot)
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AhColors.cyan,
                      shape: BoxShape.circle,
                      border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, size: 16),
                  )
                else if (l.fromId != store.me.id)
                  Avatar(store.who(l.fromId), size: 30),
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: l.copilot
                          ? AhColors.cyanSoft
                          : l.fromId == store.me.id
                              ? AhColors.lime
                              : AhColors.cardRaised,
                      borderRadius: AhRadius.mdAll,
                      border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (l.fromId != store.me.id)
                        Text(l.copilot ? 'Copilot' : store.who(l.fromId).firstName,
                            style: AhText.caption.copyWith(color: AhColors.ink, fontSize: 12)),
                      Text(l.text, style: AhText.body.copyWith(fontSize: 14.5)),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AhSpace.xs),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _ctl,
              decoration: const InputDecoration(hintText: 'Say hi to the squad', isDense: true),
              onSubmitted: _send,
            ),
          ),
          const SizedBox(width: AhSpace.xs),
          RoundIconButton(icon: Icons.send_rounded, label: 'Send', color: AhColors.lime, onTap: () => _send(_ctl.text)),
        ]),
      ]),
    );
  }

  void _send(String t) {
    StoreScope.read(context).sendChat(t);
    _ctl.clear();
  }
}
