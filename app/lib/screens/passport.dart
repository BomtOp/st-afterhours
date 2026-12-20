import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'auth.dart';
import 'journey_hub.dart';
import 'shell.dart';
import 'time_capsule.dart';

const _achievementIcons = {
  'ticket': Icons.confirmation_number_rounded,
  'butterfly': Icons.flutter_dash_rounded,
  'flag': Icons.flag_rounded,
  'compass': Icons.explore_rounded,
  'link': Icons.link_rounded,
  'group': Icons.groups_rounded,
  'star': Icons.star_rounded,
  'flame': Icons.local_fire_department_rounded,
};

class PassportTab extends StatelessWidget {
  const PassportTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pr = store.progress;
    final xp = pr.xp;
    return TabPage(
      title: 'Passport',
      subtitle: store.isLive && store.myHandle != null ? '${store.me.name} · ${store.myHandle}' : store.me.name,
      trailing: store.isLive
          ? RoundIconButton(
              icon: Icons.logout_rounded,
              label: 'Sign out',
              onTap: () async {
                final live = store.live!;
                await store.signOut();
                if (!context.mounted) return;
                await Navigator.of(context, rootNavigator: true)
                    .pushAndRemoveUntil(comicRoute(AuthGate(live: live)), (_) => false);
              })
          : null,
      children: [
        Arrive(
          child: AhCard(
            color: AhColors.limeSoft,
            child: Row(children: [
              ToyAvatar(look: Avatar.lookFor(store.me), size: 72, ring: true),
              const SizedBox(width: AhSpace.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('LEVEL ${pr.level} · ${Levels.titleOf(xp).toUpperCase()}', style: AhText.overline),
                  RollingNumber(value: xp, format: (v) => '${v.round()} XP', style: AhText.numberL),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: AhRadius.pillAll,
                    child: Container(
                      height: 14,
                      decoration: BoxDecoration(
                        color: AhColors.card,
                        border: Border.all(color: AhColors.ink, width: AhStroke.thin),
                        borderRadius: AhRadius.pillAll,
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: Levels.progressIn(xp).clamp(0.03, 1.0),
                        child: Container(decoration: const BoxDecoration(gradient: AhColors.accentGradient)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text('${Levels.xpFor(pr.level + 1) - xp} XP to level ${pr.level + 1}', style: AhText.caption),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: AhSpace.md),
        AhCard(
          color: AhColors.cyanSoft,
          onTap: () => Navigator.of(context).push(comicRoute(const JourneyHubScreen())),
          child: Row(children: [
            const Icon(Icons.public_rounded, size: 30, color: AhColors.ink),
            const SizedBox(width: AhSpace.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('DIGITAL TWIN · PLANNER · PULSE', style: AhText.overline),
                Text('View your evolving social world, smart night plan, crowd pulse & seasonal streaks.',
                    style: AhText.caption),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AhColors.ink),
          ]),
        ),
        const SizedBox(height: AhSpace.sm),
        AhCard(
          color: AhColors.pinkSoft,
          onTap: () => Navigator.of(context).push(comicRoute(const TimeCapsuleScreen())),
          child: Row(children: [
            const Icon(Icons.auto_stories_rounded, size: 30, color: AhColors.ink),
            const SizedBox(width: AhSpace.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('TIME CAPSULE · MEMORY RECAPS', style: AhText.overline),
                Text('Relive monthly & yearly recaps, photos, people met & on-this-day reminders.',
                    style: AhText.caption),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AhColors.ink),
          ]),
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Event stamps'),
        const SizedBox(height: AhSpace.sm),
        if (pr.stamps.isEmpty)
          AhCard(
            child: Row(children: [
              const Icon(Icons.approval_outlined, size: 32),
              const SizedBox(width: AhSpace.sm),
              Expanded(child: Text('Your first stamp lands after your first event with a squad.', style: AhText.secondary)),
            ]),
          )
        else
          for (final s in pr.stamps) ...[
            Arrive(index: 1, child: _Stamp(s)),
            const SizedBox(height: AhSpace.sm),
          ],
        const SizedBox(height: AhSpace.lg),
        SectionHeader('Achievements · ${pr.unlocked.length}/${Achievements.all.length}'),
        const SizedBox(height: AhSpace.sm),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AhSpace.sm,
          crossAxisSpacing: AhSpace.sm,
          childAspectRatio: 0.72,
          children: [for (final a in Achievements.all) _Badge(a, unlocked: pr.unlocked.contains(a.id))],
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Where your XP came from'),
        const SizedBox(height: AhSpace.xs),
        Text('XP comes from showing up and helping people connect, never from opening the app.', style: AhText.caption),
        const SizedBox(height: AhSpace.sm),
        if (pr.log.isEmpty)
          Text('Nothing yet.', style: AhText.secondary)
        else
          AhCard(
            child: Column(children: [
              for (final e in pr.log.reversed.take(12))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e.source.label, style: AhText.bodyStrong.copyWith(fontSize: 14.5)),
                        Text(e.detail, style: AhText.caption),
                      ]),
                    ),
                    Text('+${e.xp}', style: AhText.numberM.copyWith(color: AhColors.limeInk)),
                  ]),
                ),
            ]),
          ),
        const SizedBox(height: AhSpace.lg),
        if (store.stamped)
          AhButton(
            label: 'Find the next one',
            icon: Icons.explore_rounded,
            onPressed: () async => shellKey.currentState?.select(Tabs.discover),
          ),
      ],
    );
  }
}

class _Stamp extends StatelessWidget {
  final PassportStamp s;
  const _Stamp(this.s);

  @override
  Widget build(BuildContext context) {
    return AhCard(
      highlighted: true,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Transform.rotate(
          angle: -0.12,
          child: Container(
            width: 74,
            height: 74,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AhColors.pinkSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AhColors.ink, width: AhStroke.bold),
            ),
            child: Text('${s.date.day}\nJAN', textAlign: TextAlign.center, style: AhText.heading.copyWith(fontSize: 18)),
          ),
        ),
        const SizedBox(width: AhSpace.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.eventTitle, style: AhText.heading.copyWith(fontSize: 20)),
            if (s.squadName != null) Text('with ${s.squadName}', style: AhText.caption),
            const SizedBox(height: 4),
            Text('Met ${s.peopleMet.join(', ')}', style: AhText.secondary.copyWith(fontSize: 14)),
            if (s.collectible != null) ...[
              const SizedBox(height: 6),
              AhPill(s.collectible!, icon: Icons.style_rounded, tone: PillTone.cyan),
            ],
            if (s.memories.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('${s.memories.length} ${s.memories.length == 1 ? 'memory' : 'memories'} saved', style: AhText.caption),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _Badge extends StatefulWidget {
  final Achievement a;
  final bool unlocked;
  const _Badge(this.a, {required this.unlocked});

  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    lowerBound: 0.92,
    upperBound: 1.08,
    value: 1.0,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _openDetail() {
    _ctrl.forward(from: 0.92).then((_) => _ctrl.animateTo(1.0, curve: Curves.elasticOut));
    final a = widget.a;
    final unlocked = widget.unlocked;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AhColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: AhRadius.lgAll,
          side: const BorderSide(color: AhColors.ink, width: AhStroke.regular),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AhSpace.lg),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1.0),
              duration: const Duration(milliseconds: 420),
              curve: Curves.elasticOut,
              builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: unlocked ? AhColors.lime : AhColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AhColors.ink, width: AhStroke.bold),
                  boxShadow: unlocked ? AhShadows.small : null,
                ),
                child: Icon(_achievementIcons[a.icon], color: unlocked ? AhColors.ink : AhColors.textMuted, size: 40),
              ),
            ),
            const SizedBox(height: AhSpace.sm),
            AhPill(unlocked ? 'UNLOCKED ✓ · +50 ST. COINS' : 'LOCKED · HOW TO EARN',
                tone: unlocked ? PillTone.lime : PillTone.neutral),
            const SizedBox(height: AhSpace.xs),
            ComicTitle(a.title, style: AhText.title),
            const SizedBox(height: 6),
            Text(a.description, textAlign: TextAlign.center, style: AhText.body),
            const SizedBox(height: AhSpace.md),
            AhButton(
              label: unlocked ? 'Awesome!' : 'Got it',
              compact: true,
              onPressed: () async => Navigator.of(ctx).pop(),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final unlocked = widget.unlocked;
    return GestureDetector(
      onTap: _openDetail,
      child: ScaleTransition(
        scale: _ctrl,
        child: Column(children: [
          AnimatedContainer(
            duration: AhMotion.of(context, AhMotion.medium),
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: unlocked ? AhColors.lime : AhColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: unlocked ? AhColors.ink : AhColors.textMuted, width: AhStroke.regular),
              boxShadow: unlocked ? AhShadows.small : null,
            ),
            child: Icon(_achievementIcons[a.icon], color: unlocked ? AhColors.ink : AhColors.textMuted, size: 28),
          ),
          const SizedBox(height: 4),
          Text(
            a.title,
            textAlign: TextAlign.center,
            style: AhText.caption.copyWith(fontSize: 11.5, color: unlocked ? AhColors.ink : AhColors.textMuted),
            maxLines: 2,
          ),
        ]),
      ),
    );
  }
}
