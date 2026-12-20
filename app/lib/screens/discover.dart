import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'copilot.dart';
import 'event.dart';
import 'offline_hub.dart';
import 'organiser.dart';
import 'pixel_world.dart';
import 'swipe_discovery.dart';
import 'shell.dart';

class DiscoverTab extends StatelessWidget {
  const DiscoverTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final picks = store.picks;
    final hero = picks.first;
    final rest = picks.skip(1).toList();
    return TabPage(
      title: 'Tonight-ish',
      subtitle: 'Hey ${store.me.firstName}. Picked for how you like to go out: ${store.me.energy.label.toLowerCase()}.',
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        RoundIconButton(
          icon: Icons.style_rounded,
          label: 'Swipe Nights',
          onTap: () => Navigator.of(context).push(comicRoute(const SwipeDiscoveryScreen())),
        ),
        const SizedBox(width: 6),
        RoundIconButton(
          icon: Icons.videogame_asset_rounded,
          label: 'Pixel Venue',
          onTap: () => Navigator.of(context).push(comicRoute(const PixelWorldScreen())),
        ),
        const SizedBox(width: 6),
        RoundIconButton(
          icon: Icons.health_and_safety_rounded,
          label: 'Offline & Safety Hub',
          onTap: () => Navigator.of(context).push(comicRoute(const OfflineHubScreen())),
        ),
        const SizedBox(width: 6),
        RoundIconButton(
          icon: Icons.chat_bubble_rounded,
          label: 'Ask the copilot',
          onTap: () => Navigator.of(context).push(comicRoute(const CopilotScreen())),
        ),
        const SizedBox(width: 6),
        RoundIconButton(
          icon: Icons.insights_rounded,
          label: 'Organiser dashboard',
          onTap: () => Navigator.of(context).push(comicRoute(const OrganiserScreen())),
        ),
        if (!store.isLive) ...[
          const SizedBox(width: 6),
          RoundIconButton(
            icon: Icons.restart_alt_rounded,
            label: 'Restart demo',
            onTap: () {
              store.reset();
              Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
            },
          ),
        ],
      ]),
      children: [
        const ModeBanner(),
        const SizedBox(height: AhSpace.sm),
        const Arrive(child: StoryStrip()),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Your top match'),
        const SizedBox(height: AhSpace.sm),
        Arrive(index: 1, child: _HeroPick(hero)),
        const SizedBox(height: AhSpace.xl),
        const SectionHeader('More for you'),
        const SizedBox(height: AhSpace.sm),
        for (final (i, p) in rest.indexed) ...[
          Arrive(index: i + 2, child: _PickRow(p)),
          const SizedBox(height: AhSpace.sm),
        ],
      ],
    );
  }
}

void openEvent(BuildContext context, String id) {
  StoreScope.read(context).viewEvent(id);
  Navigator.of(context).push(comicRoute(EventScreen(eventId: id)));
}

class _HeroPick extends StatelessWidget {
  final EventPick pick;
  const _HeroPick(this.pick);

  @override
  Widget build(BuildContext context) {
    final e = pick.event;
    return AhCard(
      highlighted: true,
      onTap: () => openEvent(context, e.id),
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 132,
          decoration: const BoxDecoration(
            color: AhColors.purple,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AhRadius.lg - 2)),
            border: Border(bottom: BorderSide(color: AhColors.ink, width: AhStroke.regular)),
          ),
          child: Stack(children: [
            const Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(AhRadius.lg - 2)),
                child: CustomPaint(painter: HalftonePainter(color: AhColors.ink, focus: Alignment.topRight)),
              ),
            ),
            Positioned(
              left: AhSpace.md,
              bottom: AhSpace.sm,
              right: 110,
              child: ComicTitle(e.title.toUpperCase(), style: AhText.title.copyWith(fontSize: 32)),
            ),
            const Positioned(top: 10, left: 14, child: Doodle(DoodleKind.bolt, color: AhColors.lime, fill: AhColors.lime, size: 30)),
            Positioned(
                right: AhSpace.sm,
                top: AhSpace.sm,
                child: Container(
                  decoration: const BoxDecoration(color: AhColors.card, shape: BoxShape.circle),
                  child: ScoreRing(value: pick.score, label: 'for you', size: 96),
                )),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(AhSpace.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${fmtDate(e.startsAt)} · ${e.venue} · ${fmtPrice(e.price)}', style: AhText.caption),
            const SizedBox(height: AhSpace.sm),
            ReasonsBubble(pick.reasons),
            const SizedBox(height: AhSpace.sm),
            Row(children: [
              AvatarStack(pick.soloMatches.map((c) => c.other).toList()),
              const SizedBox(width: AhSpace.xs),
              Expanded(
                child: Text('${pick.soloMatches.length} compatible solo attendees',
                    style: AhText.bodyStrong.copyWith(fontSize: 14)),
              ),
              AhPill(vibeLabels[pick.topVibe]!, icon: Icons.graphic_eq_rounded, tone: PillTone.lime),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _PickRow extends StatelessWidget {
  final EventPick pick;
  const _PickRow(this.pick);

  @override
  Widget build(BuildContext context) {
    final e = pick.event;
    final store = StoreScope.of(context);
    final unlocked = store.unlockedEvents.contains(e.id);
    return AhCard(
      onTap: () => openEvent(context, e.id),
      color: unlocked ? AhColors.limeSoft : null,
      child: Row(children: [
        ScoreRing(value: pick.score, label: '', size: 58, stroke: 6),
        const SizedBox(width: AhSpace.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (unlocked) ...[
              const AhPill('UNLOCKED BY YOUR SQUAD', icon: Icons.lock_open_rounded, tone: PillTone.lime),
              const SizedBox(height: 4),
            ],
            Text(e.title, style: AhText.heading.copyWith(fontSize: 20)),
            Text('${fmtDate(e.startsAt)} · ${fmtPrice(e.price)}', style: AhText.caption),
            const SizedBox(height: 4),
            Text(pick.reasons.isEmpty ? e.venue : pick.reasons.first.text,
                style: AhText.secondary.copyWith(fontSize: 13.5), maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: AhColors.ink),
      ]),
    );
  }
}
