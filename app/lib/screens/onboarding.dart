import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'shell.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ComicPaper(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AhSpace.page),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: AhSpace.xl),
              Transform.rotate(angle: -0.035, child: const AhPill('ST. EVENTS · CHALLENGE 03', tone: PillTone.lime)),
              const SizedBox(height: AhSpace.md),
              ComicTitle('ST.\nAFTERHOURS', style: AhText.displayL.copyWith(fontSize: 64)),
              const SizedBox(height: AhSpace.md),
              Text('Discover the night. Find your people. Leave with a squad.', style: AhText.bodyL),
              const Spacer(),
              Center(
                child: SizedBox(
                  height: 190,
                  child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
                    Positioned(
                        left: 0,
                        bottom: 0,
                        child: Bob(child: ToyFigure(look: ToyLook.fromSeed('Kabir Mehta'), pose: ToyPose.wave, height: 120))),
                    Positioned(
                        bottom: 10,
                        child: ToyFigure(look: ToyLook.fromSeed('Maya Rao'), pose: ToyPose.think, height: 150)),
                    Positioned(
                        right: 0,
                        bottom: 0,
                        child: Bob(
                            phase: 0.5,
                            child: ToyFigure(
                                look: ToyLook.fromSeed('Zoya Khan'), pose: ToyPose.cheer, height: 120, flip: true))),
                    const Positioned(top: 0, right: 30, child: Doodle(DoodleKind.star, color: AhColors.pink, size: 34)),
                    const Positioned(top: 20, left: 30, child: Doodle(DoodleKind.heart, color: AhColors.orange, size: 28)),
                  ]),
                ),
              ),
              const Spacer(),
              SpeechBubble(
                child: Text('No student should miss an experience just because they have nobody to go with.',
                    style: AhText.bodyStrong),
              ),
              const SizedBox(height: AhSpace.lg),
              AhButton(
                label: 'Start the night',
                icon: Icons.arrow_forward_rounded,
                onPressed: () async => Navigator.of(context).pushReplacement(comicRoute(const OnboardingScreen())),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final bool _live = StoreScope.read(context).isLive;
  late final TextEditingController _name = TextEditingController(text: _live ? '' : Seed.me.name);
  final _course = TextEditingController();
  final _handle = TextEditingController();
  int _year = 1;
  late Set<String> _interests = _live ? {} : {...Seed.me.interests};
  SocialEnergy _energy = Seed.me.energy;
  final Set<String> _knows = {};
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _course.dispose();
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final byCat = <InterestCategory, List<Interest>>{};
    for (final i in store.allInterests) {
      byCat.putIfAbsent(i.category, () => []).add(i);
    }
    return PageScaffold(
      title: 'Your profile',
      bottom: AhButton(
        label: 'Find my night',
        icon: Icons.auto_awesome_rounded,
        onPressed: _interests.length < 2 || _saving || (_live && _name.text.trim().isEmpty)
            ? null
            : () async {
                setState(() => _saving = true);
                await store.completeOnboarding(
                  name: _name.text,
                  interests: _interests,
                  energy: _energy,
                  course: _course.text,
                  year: _year,
                  handle: _handle.text,
                  knows: _knows,
                );
                if (!context.mounted) return;
                setState(() => _saving = false);
                if (store.onboarded) await Navigator.of(context).pushReplacement(comicRoute(const HomeShell()));
              },
      ),
      child: ListView(padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.sm, AhSpace.page, AhSpace.xl), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          ToyFigure(look: ToyLook.fromSeed(_name.text.isEmpty ? 'Maya Rao' : _name.text), pose: ToyPose.sad, height: 96),
          const SizedBox(width: AhSpace.sm),
          Expanded(
            child: SpeechBubble(
              tail: BubbleTail.left,
              child: Text('I really want to go to Neon Nights this Saturday… but none of my friends can make it.',
                  style: AhText.body),
            ),
          ),
        ]),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Your name'),
        const SizedBox(height: AhSpace.xs),
        TextField(
            key: const ValueKey('name'),
            controller: _name,
            onChanged: (_) => setState(() {}),
            style: AhText.bodyStrong,
            decoration: const InputDecoration(hintText: 'First and last name')),
        if (_live) ...[
          const SizedBox(height: AhSpace.sm),
          Row(children: [
            Expanded(
              child: TextField(
                  controller: _course,
                  style: AhText.bodyStrong,
                  decoration: const InputDecoration(hintText: 'Course, e.g. B.Des', isDense: true)),
            ),
            const SizedBox(width: AhSpace.xs),
            DropdownButton<int>(
              value: _year,
              items: [for (var y = 1; y <= 5; y++) DropdownMenuItem(value: y, child: Text('Year $y'))],
              onChanged: (v) => setState(() => _year = v ?? 1),
            ),
          ]),
          const SizedBox(height: AhSpace.lg),
          const SectionHeader('Contact handle'),
          const SizedBox(height: AhSpace.xs),
          Text('Instagram or phone. Only shown to people you both choose to stay in touch with.', style: AhText.secondary),
          const SizedBox(height: AhSpace.xs),
          TextField(
              controller: _handle,
              style: AhText.bodyStrong,
              decoration: const InputDecoration(hintText: '@yourhandle', isDense: true)),
        ],
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('How do you like to go out?'),
        const SizedBox(height: AhSpace.xs),
        Text('We match on how you want to experience an event, not just which one.', style: AhText.secondary),
        const SizedBox(height: AhSpace.sm),
        Wrap(spacing: AhSpace.xs, runSpacing: AhSpace.xs, children: [
          for (final e in SocialEnergy.values)
            _Chip(label: e.label, selected: _energy == e, onTap: () => setState(() => _energy = e)),
        ]),
        const SizedBox(height: AhSpace.lg),
        SectionHeader('What are you into? (${_interests.length})'),
        const SizedBox(height: AhSpace.sm),
        for (final entry in byCat.entries) ...[
          Text(entry.key.name.toUpperCase(), style: AhText.caption),
          const SizedBox(height: 6),
          Wrap(spacing: AhSpace.xs, runSpacing: AhSpace.xs, children: [
            for (final i in entry.value)
              _Chip(
                label: i.label,
                selected: _interests.contains(i.id),
                onTap: () => setState(() {
                  _interests = {..._interests};
                  if (!_interests.remove(i.id)) _interests.add(i.id);
                }),
              ),
          ]),
          const SizedBox(height: AhSpace.sm),
        ],
        if (_live) ...[
          const SizedBox(height: AhSpace.md),
          const SectionHeader('Already know anyone here?'),
          const SizedBox(height: AhSpace.xs),
          Text('Seeds your social graph, so matches can say "friend of a friend".', style: AhText.secondary),
          const SizedBox(height: AhSpace.sm),
          Wrap(spacing: AhSpace.xs, runSpacing: AhSpace.xs, children: [
            for (final p in store.engine.students.values.where((p) => p.id != store.me.id && p.name.isNotEmpty))
              _Chip(
                label: p.name,
                selected: _knows.contains(p.id),
                onTap: () => setState(() => _knows.contains(p.id) ? _knows.remove(p.id) : _knows.add(p.id)),
              ),
          ]),
        ],
        if (store.error != null) ...[
          const SizedBox(height: AhSpace.md),
          Text(store.error!, style: AhText.bodyStrong.copyWith(color: AhColors.danger)),
        ],
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AhMotion.of(context, AhMotion.fast),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AhColors.lime : AhColors.card,
            borderRadius: AhRadius.pillAll,
            border: Border.all(color: AhColors.ink, width: selected ? AhStroke.regular : AhStroke.thin),
            boxShadow: selected ? AhShadows.small : null,
          ),
          child: Text(label, style: AhText.bodyStrong.copyWith(fontSize: 14)),
        ),
      ),
    );
  }
}
