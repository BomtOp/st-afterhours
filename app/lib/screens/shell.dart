import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';

import 'discover.dart';
import 'graph.dart';
import 'passport.dart';
import 'quests.dart';
import 'squad.dart';

/// Global handle so screens can jump tabs (e.g. after joining a squad).
final shellKey = GlobalKey<AhTabShellState>();

abstract final class Tabs {
  static const discover = 0, squad = 1, quests = 2, graph = 3, passport = 4;
}

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AhTabShell(
        key: shellKey,
        tabs: [
          AhTab(
              label: 'Discover',
              icon: Icons.explore_outlined,
              activeIcon: Icons.explore_rounded,
              builder: (_) => const DiscoverTab()),
          AhTab(
              label: 'Squad',
              icon: Icons.groups_outlined,
              activeIcon: Icons.groups_rounded,
              builder: (_) => const SquadTab()),
          AhTab(
              label: 'Quests',
              icon: Icons.flag_outlined,
              activeIcon: Icons.flag_rounded,
              builder: (_) => const QuestsTab()),
          AhTab(
              label: 'Graph',
              icon: Icons.hub_outlined,
              activeIcon: Icons.hub_rounded,
              builder: (_) => const GraphTab()),
          AhTab(
              label: 'Passport',
              icon: Icons.badge_outlined,
              activeIcon: Icons.badge_rounded,
              builder: (_) => const PassportTab()),
        ],
      ),
    );
  }
}

/// Tab page frame: paper, safe area and a big title.
class TabPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? trailing;
  const TabPage({super.key, required this.title, this.subtitle, required this.children, this.trailing});

  @override
  Widget build(BuildContext context) {
    return ComicPaper(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(AhSpace.page, AhSpace.md, AhSpace.page, ahTabBarHeight + AhSpace.xl),
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(child: ComicTitle(title, style: AhText.displayM)),
              ]),
              if (subtitle != null) ...[
                const SizedBox(height: AhSpace.xxs),
                Text(subtitle!, style: AhText.secondary),
              ],
              if (trailing != null) ...[
                const SizedBox(height: AhSpace.sm),
                trailing!,
              ],
            ]),
            const SizedBox(height: AhSpace.md),
            const ErrorBanner(),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Says whether this is the live app or the offline demo.
class ModeBanner extends StatelessWidget {
  const ModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final live = store.isLive;
    return Row(children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: live ? AhColors.success : AhColors.warning,
          shape: BoxShape.circle,
          border: Border.all(color: AhColors.ink, width: 1),
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          live
              ? 'LIVE · ${store.engine.students.length} students on St. AFTERHOURS'
              : 'OFFLINE DEMO · other students are simulated on this phone',
          style: AhText.caption.copyWith(color: AhColors.ink),
        ),
      ),
    ]);
  }
}

/// A failed live call, shown once and dismissable.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final e = store.error;
    if (e == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AhSpace.sm),
      child: AhCard(
        color: AhColors.dangerSoft,
        padding: const EdgeInsets.all(AhSpace.sm),
        child: Row(children: [
          const Icon(Icons.wifi_off_rounded, color: AhColors.ink),
          const SizedBox(width: AhSpace.xs),
          Expanded(child: Text(e, style: AhText.caption.copyWith(color: AhColors.ink), maxLines: 3)),
          IconButton(icon: const Icon(Icons.close_rounded), onPressed: store.clearError, tooltip: 'Dismiss'),
        ]),
      ),
    );
  }
}
