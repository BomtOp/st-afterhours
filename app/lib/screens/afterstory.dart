import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'shell.dart';

/// Post-event: mutual connection exchange, the memory wall, and the next
/// chapter the squad unlocked.
class AfterstoryScreen extends StatefulWidget {
  const AfterstoryScreen({super.key});

  @override
  State<AfterstoryScreen> createState() => _AfterstoryScreenState();
}

class _AfterstoryScreenState extends State<AfterstoryScreen> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.squad!;
    final people = [
      ...s.others(store.me.id),
      if (store.recruitedId != null) store.student(store.recruitedId!),
    ];
    final follow = s.event.followUpId == null ? null : store.event(s.event.followUpId!);
    return PageScaffold(
      title: 'The afterstory',
      bottom: AhButton(
        label: store.stamped ? 'Open my passport' : 'Stamp my passport',
        icon: Icons.approval_rounded,
        onPressed: () async {
          store.stampPassport();
          Navigator.of(context).popUntil((r) => r.isFirst);
          shellKey.currentState?.select(Tabs.passport);
        },
      ),
      child: ListView(padding: const EdgeInsets.fromLTRB(AhSpace.page, 0, AhSpace.page, AhSpace.xl), children: [
        Text('${s.event.title} is over. Here\'s what you keep.', style: AhText.secondary),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Stay connected?'),
        const SizedBox(height: AhSpace.xs),
        Text('Nothing is shared automatically. Contacts appear only when you both say yes.', style: AhText.secondary),
        const SizedBox(height: AhSpace.sm),
        for (final (i, p) in people.indexed) ...[
          Arrive(index: i, child: _ExchangeRow(p)),
          const SizedBox(height: AhSpace.xs),
        ],
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Memory wall'),
        const SizedBox(height: AhSpace.sm),
        _MemoryWall(memories: [
          ..._seedMemories(s),
          ...store.memories,
        ]),
        const SizedBox(height: AhSpace.sm),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _note,
              decoration: const InputDecoration(hintText: 'Add a highlight from tonight', isDense: true),
              onSubmitted: _add,
            ),
          ),
          const SizedBox(width: AhSpace.xs),
          RoundIconButton(icon: Icons.add_rounded, label: 'Add memory', color: AhColors.lime, onTap: () => _add(_note.text)),
        ]),
        if (follow != null && store.unlockedEvents.contains(follow.id)) ...[
          const SizedBox(height: AhSpace.lg),
          const SectionHeader('Next chapter unlocked'),
          const SizedBox(height: AhSpace.sm),
          AhCard(
            highlighted: true,
            color: AhColors.limeSoft,
            child: Row(children: [
              const Doodle(DoodleKind.star, color: AhColors.ink, fill: AhColors.pink, size: 40),
              const SizedBox(width: AhSpace.sm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(follow.title, style: AhText.heading.copyWith(fontSize: 20)),
                  Text('${fmtDate(follow.startsAt)} · ${follow.venue}', style: AhText.caption),
                  const SizedBox(height: 4),
                  Text('Only for squads who finished ${Seed.festivalQuest.title}. ${s.name} has 5 spots held.',
                      style: AhText.secondary.copyWith(fontSize: 14)),
                ]),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  List<Memory> _seedMemories(Squad s) {
    final o = s.others(StoreScope.read(context).me.id);
    return [
      if (o.isNotEmpty) Memory(o[0].id, 'That encore. I can\'t hear anything and I don\'t care.', MemoryKind.highlight),
      if (o.length > 1) Memory(o[1].id, 'Film roll #3: squad at Lantern Gate', MemoryKind.photo),
      if (o.length > 2) Memory(o[2].id, 'Silent disco channel 2 forever', MemoryKind.note),
    ];
  }

  void _add(String t) {
    StoreScope.read(context).addMemory(t, MemoryKind.note);
    _note.clear();
  }
}

class _ExchangeRow extends StatelessWidget {
  final Student p;
  const _ExchangeRow(this.p);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final st = store.exchanges[p.id] ?? ExchangeState.none;
    return AhCard(
      padding: const EdgeInsets.all(AhSpace.sm),
      child: Row(children: [
        Avatar(p, size: 42),
        const SizedBox(width: AhSpace.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, style: AhText.bodyStrong),
            Text(
              switch (st) {
                ExchangeState.none => 'Met at ${store.squad!.event.title}',
                ExchangeState.asked => 'Waiting for ${p.firstName} to opt in…',
                ExchangeState.mutual => 'Connected · ${store.handleFor(p.id)}',
                ExchangeState.declined => '${p.firstName} kept it to the squad for now. That\'s fine.',
              },
              style: AhText.caption,
            ),
          ]),
        ),
        switch (st) {
          ExchangeState.none => AhButton(
              label: 'Stay in touch',
              compact: true,
              expand: false,
              onPressed: () async => store.askToConnect(p.id),
            ),
          ExchangeState.asked => const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3)),
          ExchangeState.mutual => const Icon(Icons.favorite_rounded, color: AhColors.pink),
          ExchangeState.declined => const Icon(Icons.do_not_disturb_on_outlined, color: AhColors.textMuted),
        },
      ]),
    );
  }
}

class _MemoryWall extends StatelessWidget {
  final List<Memory> memories;
  const _MemoryWall({required this.memories});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    const tints = [AhColors.limeSoft, AhColors.pinkSoft, AhColors.cyanSoft, AhColors.warningSoft];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AhSpace.sm,
      crossAxisSpacing: AhSpace.sm,
      childAspectRatio: 1.05,
      children: [
        for (final (i, m) in memories.indexed)
          Transform.rotate(
            angle: (i.isEven ? -1 : 1) * 0.02,
            child: Container(
              padding: const EdgeInsets.all(AhSpace.sm),
              decoration: BoxDecoration(
                color: m.kind == MemoryKind.photo ? AhColors.card : tints[i % tints.length],
                borderRadius: AhRadius.mdAll,
                border: Border.all(color: AhColors.ink, width: AhStroke.regular),
                boxShadow: AhShadows.small,
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (m.kind == MemoryKind.photo)
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AhColors.purple,
                        borderRadius: AhRadius.smAll,
                        border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                      ),
                      child: Stack(children: [
                        const Positioned.fill(
                            child: CustomPaint(painter: HalftonePainter(color: AhColors.ink, focus: Alignment.bottomLeft))),
                        Center(
                          child: AvatarStack(store.squad?.members ?? const [], size: 26),
                        ),
                      ]),
                    ),
                  )
                else
                  const Icon(Icons.format_quote_rounded, size: 22),
                const SizedBox(height: 4),
                Text(m.text,
                    style: AhText.body.copyWith(fontSize: 13.5), maxLines: m.kind == MemoryKind.photo ? 2 : 4,
                    overflow: TextOverflow.ellipsis),
                if (m.kind != MemoryKind.photo) const Spacer(),
                Text('— ${m.byId == store.me.id ? 'you' : store.student(m.byId).firstName}', style: AhText.caption),
              ]),
            ),
          ),
      ],
    );
  }
}
