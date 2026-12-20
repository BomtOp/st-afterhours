import 'dart:async';

import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/store.dart';
import '../widgets/common.dart';

/// Organiser Intelligence: what the night did for solo students, refreshed
/// every few seconds from live data.
class OrganiserScreen extends StatefulWidget {
  const OrganiserScreen({super.key});

  @override
  State<OrganiserScreen> createState() => _OrganiserScreenState();
}

class _OrganiserScreenState extends State<OrganiserScreen> {
  String? _eventId;
  OrganiserStats? _stats;
  List<({String id, String name, String point, String code, int size})> _squads = const [];
  Timer? _timer;
  DateTime? _updated;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_eventId == null) {
      _eventId = StoreScope.read(context).focusEventId;
      _load();
      _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final store = StoreScope.read(context);
    final id = _eventId!;
    final results = await Future.wait([store.organiserStats(id), store.squadsAt(id)]);
    if (!mounted || id != _eventId) return;
    setState(() {
      _stats = results[0] as OrganiserStats;
      _squads = results[1] as List<({String id, String name, String point, String code, int size})>;
      _updated = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = _stats;
    final ev = store.event(_eventId!);
    final quest = store.questFor(ev.id);
    return PageScaffold(
      title: 'Organiser',
      child: ListView(padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl), children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final e in store.engine.events.values)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _eventId = e.id;
                      _stats = null;
                      _squads = const [];
                    });
                    _load();
                  },
                  child: AhPill(e.title, tone: e.id == _eventId ? PillTone.lime : PillTone.neutral),
                ),
              ),
          ]),
        ),
        const SizedBox(height: AhSpace.sm),
        Row(children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: store.isLive ? AhColors.success : AhColors.warning, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              store.isLive
                  ? 'Live from every attendee${_updated == null ? '' : ' · updated ${_ago(_updated!)}'}'
                  : 'Offline demo: counts from this phone',
              style: AhText.caption,
            ),
          ),
        ]),
        const SizedBox(height: AhSpace.md),
        if (s == null)
          const AhSkeleton(height: 280)
        else ...[
          Row(children: [
            Expanded(child: _Big(label: 'Registered', value: s.registered, tone: AhColors.cyanSoft)),
            const SizedBox(width: AhSpace.sm),
            Expanded(
                child: _Big(
                    label: 'Turned up', value: s.checkedIn, sub: _pct(s.checkedIn, s.registered), tone: AhColors.limeSoft)),
          ]),
          const SizedBox(height: AhSpace.sm),
          Row(children: [
            Expanded(child: _Big(label: 'Came solo', value: s.solo, tone: AhColors.pinkSoft)),
            const SizedBox(width: AhSpace.sm),
            Expanded(
                child: _Big(
                    label: 'Solos in squads', value: s.soloInSquads, sub: _pct(s.soloInSquads, s.solo), tone: AhColors.limeSoft)),
          ]),
          const SizedBox(height: AhSpace.lg),
          const SectionHeader('Solo to squad funnel'),
          const SizedBox(height: AhSpace.xs),
          AhCard(
            child: Column(children: [
              _Bar('Came solo', s.solo, s.solo),
              _Bar('Mutual waves', s.mutualWaves, s.solo),
              _Bar('Joined a squad', s.soloInSquads, s.solo),
              _Bar('Arrived at meetup', s.arrived, s.inSquads == 0 ? s.solo : s.inSquads),
              _Bar('Stayed connected', s.connections, s.solo),
            ]),
          ),
          if (quest != null) ...[
            const SizedBox(height: AhSpace.lg),
            SectionHeader('Quest: ${quest.title}'),
            const SizedBox(height: AhSpace.xs),
            AhCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.questsFinished} of ${s.squads} squads finished · ${s.questsStarted} started',
                    style: AhText.bodyStrong),
                const SizedBox(height: AhSpace.xs),
                for (final step in quest.steps) _Bar(step.title, s.stepCounts[step.id] ?? 0, s.squads == 0 ? 1 : s.squads),
              ]),
            ),
          ],
          const SizedBox(height: AhSpace.lg),
          const SectionHeader('Connections formed'),
          const SizedBox(height: AhSpace.xs),
          Row(children: [
            Expanded(child: _Small(Icons.handshake_rounded, '${s.connections}', 'mutual exchanges')),
            const SizedBox(width: AhSpace.xs),
            Expanded(child: _Small(Icons.chat_rounded, '${s.messages}', 'squad messages')),
            const SizedBox(width: AhSpace.xs),
            Expanded(child: _Small(Icons.photo_camera_rounded, '${s.memories}', 'memories')),
          ]),
          const SizedBox(height: AhSpace.lg),
          const SectionHeader('Meetup QR codes'),
          const SizedBox(height: AhSpace.xs),
          Text('Print one per squad and post it at the meetup point. Members scan it to check in.',
              style: AhText.secondary),
          const SizedBox(height: AhSpace.sm),
          if (_squads.isEmpty)
            const AhEmptyState(icon: Icons.qr_code_2_rounded, title: 'No squads yet', message: 'They appear here as soon as one forms.')
          else
            for (final q in _squads)
              Padding(
                padding: const EdgeInsets.only(bottom: AhSpace.sm),
                child: AhCard(
                  child: Row(children: [
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(4),
                      child: QrImageView(
                          data: 'afterhours://checkin/${q.id}/${q.code}', size: 96, padding: EdgeInsets.zero),
                    ),
                    const SizedBox(width: AhSpace.sm),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(q.name, style: AhText.bodyStrong),
                        Text('${q.point} · ${q.size} members', style: AhText.caption),
                        const SizedBox(height: 4),
                        Text(q.code, style: AhText.numberM.copyWith(letterSpacing: 4)),
                      ]),
                    ),
                  ]),
                ),
              ),
        ],
      ]),
    );
  }

  static String _pct(int a, int b) => b == 0 ? '–' : '${(a * 100 / b).round()}%';
  static String _ago(DateTime t) {
    final s = DateTime.now().difference(t).inSeconds;
    return s < 5 ? 'just now' : '${s}s ago';
  }
}

class _Big extends StatelessWidget {
  final String label;
  final int value;
  final String? sub;
  final Color tone;
  const _Big({required this.label, required this.value, this.sub, required this.tone});

  @override
  Widget build(BuildContext context) => AhCard(
        color: tone,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(), style: AhText.overline.copyWith(fontSize: 13)),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$value', style: AhText.numberL),
            if (sub != null) ...[
              const SizedBox(width: 6),
              Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(sub!, style: AhText.numberS)),
            ],
          ]),
        ]),
      );
}

class _Bar extends StatelessWidget {
  final String label;
  final int value;
  final int of;
  const _Bar(this.label, this.value, this.of);

  @override
  Widget build(BuildContext context) {
    final f = of <= 0 ? 0.0 : (value / of).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: AhText.secondary, overflow: TextOverflow.ellipsis)),
          Text('$value', style: AhText.numberS),
        ]),
        const SizedBox(height: 4),
        Container(
          height: 12,
          decoration: BoxDecoration(
            color: AhColors.cardRaised,
            borderRadius: AhRadius.pillAll,
            border: Border.all(color: AhColors.ink, width: AhStroke.thin),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: AhMotion.of(context, AhMotion.slow),
              curve: AhMotion.standard,
              widthFactor: f,
              child: Container(decoration: const BoxDecoration(color: AhColors.cyan, borderRadius: AhRadius.pillAll)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Small extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Small(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) => AhCard(
        child: Column(children: [
          Icon(icon, color: AhColors.ink),
          Text(value, style: AhText.numberM),
          Text(label, style: AhText.caption, textAlign: TextAlign.center),
        ]),
      );
}
