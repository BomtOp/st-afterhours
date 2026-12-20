import 'dart:math';

import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';

/// Houses the remaining standout features from the 33-feature architecture:
/// - #30 Digital Twin of Your Social Life (evolving personal journey world)
/// - #13 Seasonal Campaigns & #15 Squad Streaks & #16 Community Reputation
/// - #24 Smart Event Planner (personalised night itinerary)
/// - #25 Crowd & Social Pulse (consent-based aggregated venue activity)
class JourneyHubScreen extends StatefulWidget {
  final int initialTab; // 0: Digital Twin, 1: Smart Planner, 2: Crowd Pulse, 3: Campaigns
  const JourneyHubScreen({super.key, this.initialTab = 0});

  @override
  State<JourneyHubScreen> createState() => _JourneyHubScreenState();
}

class _JourneyHubScreenState extends State<JourneyHubScreen> {
  late int _tab = widget.initialTab;
  bool _joinedSeason = true;
  int _kudosGiven = 0;

  static const _tabs = [
    (label: 'Digital Twin', icon: Icons.public_rounded),
    (label: 'Planner', icon: Icons.event_note_rounded),
    (label: 'Pulse', icon: Icons.graphic_eq_rounded),
    (label: 'Seasons', icon: Icons.local_fire_department_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Social Journey',
      child: Column(children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AhSpace.page),
            scrollDirection: Axis.horizontal,
            itemCount: _tabs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: AhPill(
                _tabs[i].label,
                icon: _tabs[i].icon,
                tone: _tab == i ? PillTone.lime : PillTone.neutral,
              ),
            ),
          ),
        ),
        const SizedBox(height: AhSpace.sm),
        Expanded(
          child: switch (_tab) {
            0 => const _DigitalTwinView(),
            1 => const _SmartPlannerView(),
            2 => const _CrowdPulseView(),
            _ => _CampaignsAndStreaksView(
                joinedSeason: _joinedSeason,
                kudosGiven: _kudosGiven,
                onToggleSeason: () => setState(() => _joinedSeason = !_joinedSeason),
                onGiveKudos: () => setState(() => _kudosGiven++),
              ),
          },
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// #30 Digital Twin of Your Social Life
// ---------------------------------------------------------------------------

class _DigitalTwinView extends StatelessWidget {
  const _DigitalTwinView();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final stamps = store.progress.stamps.length;
    final connections = store.graph.friendsOf(store.me.id).length;
    final memories = store.memories.length;
    final hasSquad = store.squad != null;
    final repPct = (store.me.reputation * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        AhCard(
          color: const Color(0xFF1F1633),
          padding: const EdgeInsets.all(AhSpace.sm),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const AhPill('YOUR SOCIAL TWIN', tone: PillTone.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'LVL ${store.progress.level} WORLD',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: AhText.overline.copyWith(color: AhColors.lime),
                ),
              ),
            ]),
            const SizedBox(height: AhSpace.sm),
            SizedBox(
              height: 210,
              width: double.infinity,
              child: CustomPaint(
                painter: _DigitalTwinWorldPainter(
                  stamps: stamps,
                  connections: connections,
                  hasSquad: hasSquad,
                  memories: memories,
                ),
              ),
            ),
            const SizedBox(height: AhSpace.xs),
            Text(
              'An evolving map of your real-world journey — not your live location. Every event, squad and memory grows your world.',
              style: AhText.caption.copyWith(color: Colors.white70),
            ),
          ]),
        ),
        const SizedBox(height: AhSpace.md),
        Row(children: [
          Expanded(
            child: AhCard(
              color: AhColors.limeSoft,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('SQUAD STREAK', style: AhText.overline),
                Text(hasSquad ? '3 Events' : '1 Event', style: AhText.numberL),
                Text('Collaborative streak', style: AhText.caption),
              ]),
            ),
          ),
          const SizedBox(width: AhSpace.sm),
          Expanded(
            child: AhCard(
              color: AhColors.cyanSoft,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('REPUTATION', style: AhText.overline),
                Text('$repPct%', style: AhText.numberL),
                Text('Welcoming & reliable', style: AhText.caption),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: AhSpace.md),
        const SectionHeader('World milestones'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _MilestoneRow('Events stamped', '$stamps unlocked', stamps > 0),
            const SizedBox(height: 6),
            _MilestoneRow('Squad island', hasSquad ? store.squad!.name : 'Join a squad to unlock', hasSquad),
            const SizedBox(height: 6),
            _MilestoneRow('Friend constellations', '$connections connections', connections > 0),
            const SizedBox(height: 6),
            _MilestoneRow('Memory lanterns', '$memories saved', memories > 0),
          ]),
        ),
      ],
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  final String label;
  final String detail;
  final bool active;
  const _MilestoneRow(this.label, this.detail, this.active);

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(active ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 18, color: active ? AhColors.success : AhColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: AhText.bodyStrong)),
        Text(detail, style: AhText.caption),
      ]);
}

class _DigitalTwinWorldPainter extends CustomPainter {
  final int stamps;
  final int connections;
  final bool hasSquad;
  final int memories;
  _DigitalTwinWorldPainter({
    required this.stamps,
    required this.connections,
    required this.hasSquad,
    required this.memories,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Starfield
    final star = Paint()..color = Colors.white.withValues(alpha: 0.55);
    for (var i = 0; i < 24; i++) {
      final sx = ((i * 73) % 97) / 97 * size.width;
      final sy = ((i * 41) % 89) / 89 * size.height;
      canvas.drawRect(Rect.fromLTWH(sx, sy, 2.5, 2.5), star);
    }

    // Orbit rings
    final center = Offset(size.width / 2, size.height / 2);
    final ring = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 46, ring);
    canvas.drawCircle(center, 82, ring);

    // Core island ("YOU")
    canvas.drawCircle(center, 24, Paint()..color = AhColors.lime);
    canvas.drawCircle(
      center,
      24,
      Paint()
        ..color = AhColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Orbiting nodes representing real-world journey
    final nodes = [
      (label: 'Events', color: AhColors.cyan, angle: -pi / 3, r: 66.0, lit: stamps > 0),
      (label: 'Squad', color: AhColors.pink, angle: pi / 4, r: 72.0, lit: hasSquad),
      (label: 'Friends', color: const Color(0xFFFFB703), angle: 3 * pi / 4, r: 68.0, lit: connections > 0),
      (label: 'Memories', color: AhColors.purple, angle: -3 * pi / 4, r: 64.0, lit: memories > 0),
    ];

    for (final n in nodes) {
      final p = Offset(center.dx + cos(n.angle) * n.r, center.dy + sin(n.angle) * n.r);
      canvas.drawLine(
        center,
        p,
        Paint()
          ..color = n.lit ? n.color.withValues(alpha: 0.6) : Colors.white24
          ..strokeWidth = 2,
      );
      canvas.drawCircle(p, 13, Paint()..color = n.lit ? n.color : Colors.white24);
      canvas.drawCircle(
        p,
        13,
        Paint()
          ..color = AhColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: n.label,
          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(p.dx - tp.width / 2, p.dy + 15));
    }
  }

  @override
  bool shouldRepaint(covariant _DigitalTwinWorldPainter old) =>
      old.stamps != stamps || old.connections != connections || old.hasSquad != hasSquad || old.memories != memories;
}

// ---------------------------------------------------------------------------
// #24 Smart Event Planner
// ---------------------------------------------------------------------------

class _SmartPlannerView extends StatelessWidget {
  const _SmartPlannerView();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final top = store.picks.first.event;
    final squadName = store.squad?.name ?? 'Your Solo-to-Squad group';
    final meetup = store.squad?.meetupPoint ?? 'Fairy Lights Arch';

    final plan = [
      (time: '18:15', title: 'Leave hostel / campus shuttle', detail: '15 min travel buffer · Offline QR Pass ready'),
      (time: '18:30', title: 'Check in at ${top.venue}', detail: 'Show Offline QR Pass at Gate 2'),
      (time: '19:15', title: 'Meet $squadName', detail: 'Landmark: $meetup · Icebreakers loaded'),
      (time: '20:00', title: 'Try ${top.activities.isNotEmpty ? top.activities.first.name : "Collaborative Quest"}',
          detail: 'Best window for your ${store.me.energy.label.toLowerCase()} vibe'),
      (time: '22:30', title: 'Afterstory & Mutual Exchange', detail: 'Save memories & opt-in to stay connected'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        AhCard(
          color: AhColors.limeSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('SMART NIGHT PLANNER', style: AhText.overline),
            const SizedBox(height: 2),
            Text(top.title, style: AhText.heading),
            Text(
              'Built around your schedule, budget (₹${store.me.budget}), and ${store.me.energy.label.toLowerCase()} energy.',
              style: AhText.caption,
            ),
          ]),
        ),
        const SizedBox(height: AhSpace.md),
        for (final step in plan) ...[
          AhCard(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AhPill(step.time, tone: PillTone.lime),
              const SizedBox(width: AhSpace.sm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(step.title, style: AhText.bodyStrong),
                  const SizedBox(height: 2),
                  Text(step.detail, style: AhText.caption),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: AhSpace.xs),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// #25 Crowd & Social Pulse (Consent-based Aggregated Signals)
// ---------------------------------------------------------------------------

class _CrowdPulseView extends StatelessWidget {
  const _CrowdPulseView();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final ev = store.event(store.focusEventId);
    final attendees = store.engine.attendance.where((a) => a.eventId == ev.id).toList();
    final total = attendees.length.clamp(1, 50);
    final soloCount = attendees.where((a) => a.solo).length;
    final acts = ev.activities;

    final zones = [
      for (var i = 0; i < acts.length; i++)
        (
          name: '${acts[i].name} · ${acts[i].area}',
          level: ((0.38 + ((total + i * 3) % 6) * 0.10)).clamp(0.25, 0.95),
          status: i == 0
              ? 'Buzzing'
              : (i == 1 ? 'Welcoming' : 'Easy to join'),
          squads: i == 0
              ? '$total attendees nearby · $soloCount solo'
              : (store.squad != null && i == 1
                  ? '${store.squad!.name} meeting nearby'
                  : '${(total ~/ 3) + 1} small groups active'),
        ),
      if (acts.isEmpty)
        (
          name: ev.venue,
          level: (total / 15).clamp(0.35, 0.92),
          status: 'Active',
          squads: '$total registered · $soloCount coming solo',
        ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        AhCard(
          color: AhColors.cyanSoft,
          child: Row(children: [
            const Icon(Icons.privacy_tip_rounded, size: 22, color: AhColors.ink),
            const SizedBox(width: AhSpace.xs),
            Expanded(
              child: Text(
                'Aggregated from opted-in check-ins only. Individual locations are never shared.',
                style: AhText.caption,
              ),
            ),
          ]),
        ),
        const SizedBox(height: AhSpace.md),
        for (final z in zones) ...[
          AhCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(z.name, style: AhText.bodyStrong)),
                AhPill(z.status, tone: z.level > 0.7 ? PillTone.lime : PillTone.neutral),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: AhRadius.pillAll,
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: AhColors.surface,
                    border: Border.all(color: AhColors.ink, width: 1.5),
                    borderRadius: AhRadius.pillAll,
                  ),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: z.level,
                    child: Container(color: z.level > 0.7 ? AhColors.pink : AhColors.lime),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(z.squads, style: AhText.caption),
            ]),
          ),
          const SizedBox(height: AhSpace.xs),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// #13 Seasonal Campaigns · #15 Squad Streaks · #16 Community Reputation
// ---------------------------------------------------------------------------

class _CampaignsAndStreaksView extends StatelessWidget {
  final bool joinedSeason;
  final int kudosGiven;
  final VoidCallback onToggleSeason;
  final VoidCallback onGiveKudos;

  const _CampaignsAndStreaksView({
    required this.joinedSeason,
    required this.kudosGiven,
    required this.onToggleSeason,
    required this.onGiveKudos,
  });

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final rep = (store.me.reputation * 100).round();
    final eventsDone = store.progress.stamps.length + (store.squad != null ? 1 : 0);
    final streakCount = (eventsDone + 1).clamp(1, 12);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        const SectionHeader('Seasonal campaign'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          color: AhColors.limeSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const AhPill('WINTER FEST SEASON', tone: PillTone.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '12 days left',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: AhText.caption,
                ),
              ),
            ]),
            const SizedBox(height: AhSpace.xs),
            Text('No One Goes Solo Challenge', style: AhText.heading),
            Text(
              'Attend 2 campus events with a squad and welcome 1 solo attendee to unlock the Winter Star collectible.',
              style: AhText.body,
            ),
            const SizedBox(height: AhSpace.sm),
            AhButton(
              label: joinedSeason ? 'Joined · $eventsDone/2 events done' : 'Join seasonal campaign',
              compact: true,
              variant: joinedSeason ? AhButtonVariant.secondary : AhButtonVariant.primary,
              onPressed: () async => onToggleSeason(),
            ),
          ]),
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Collaborative squad streak'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          child: Row(children: [
            const Icon(Icons.local_fire_department_rounded, size: 36, color: AhColors.pink),
            const SizedBox(width: AhSpace.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$streakCount-Event Squad Streak', style: AhText.bodyStrong),
                Text(
                  'Earned together by showing up for each other — never a solo attendance leaderboard.',
                  style: AhText.caption,
                ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Community reputation'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          color: AhColors.cyanSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('TRUSTED & WELCOMING · $rep%', style: AhText.overline),
            const SizedBox(height: 4),
            Text(
              'Built on verified check-ins, welcoming newcomers, and helpful squadmate kudos — not follower counts.',
              style: AhText.body,
            ),
            const SizedBox(height: AhSpace.sm),
            AhButton(
              label: kudosGiven == 0 ? 'Send welcoming kudos to squad' : 'Kudos sent ($kudosGiven) ★',
              compact: true,
              onPressed: () async => onGiveKudos(),
            ),
          ]),
        ),
      ],
    );
  }
}
