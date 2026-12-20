import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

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
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ComicTitle(title, style: AhText.displayM),
                  if (subtitle != null) ...[
                    const SizedBox(height: AhSpace.xxs),
                    Text(subtitle!, style: AhText.secondary),
                  ],
                ]),
              ),
              if (trailing != null) trailing!,
            ]),
            const SizedBox(height: AhSpace.md),
            ...children,
          ],
        ),
      ),
    );
  }
}
