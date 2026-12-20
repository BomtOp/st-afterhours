import 'dart:async';
import 'dart:math';

import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show RealtimeChannel;

import '../data/live.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import '../widgets/pixel_avatar.dart';

class _VenueStall {
  final String id;
  final String name;
  final String category;
  final String blurb;
  final Offset pos; // normalized 0..1 on map
  final Color awningA;
  final Color awningB;
  final List<({String item, String priceLabel, int price})> offerings;

  const _VenueStall({
    required this.id,
    required this.name,
    required this.category,
    required this.blurb,
    required this.pos,
    required this.awningA,
    required this.awningB,
    required this.offerings,
  });
}

const _stalls = [
  _VenueStall(
    id: 'dough_bites',
    name: 'Dough Bites Truck',
    category: 'Food Truck',
    blurb: 'Warm glazed mini-donuts, cold brew & late-night snacks.',
    pos: Offset(0.78, 0.44),
    awningA: Color(0xFFE04B4B),
    awningB: Color(0xFFFFF5E4),
    offerings: [
      (item: 'Glazed Dough Bites (6pc)', priceLabel: '₹120', price: 120),
      (item: 'Iced Matcha Latte', priceLabel: '₹140', price: 140),
      (item: 'Peri-Peri Fries', priceLabel: '₹160', price: 160),
    ],
  ),
  _VenueStall(
    id: 'vinyl_merch',
    name: 'Vinyl & Merch Booth',
    category: 'Shop & Preview',
    blurb: 'Spin indie vinyls before the set & grab limited campus zines.',
    pos: Offset(0.20, 0.36),
    awningA: Color(0xFF6B4CE6),
    awningB: Color(0xFFF3EEFF),
    offerings: [
      (item: 'Vinyl Listening Preview', priceLabel: 'FREE', price: 0),
      (item: 'Neon Nights Tote Bag', priceLabel: '₹299', price: 299),
      (item: 'Campus Indie Zine', priceLabel: '₹90', price: 90),
    ],
  ),
  _VenueStall(
    id: 'main_stage',
    name: 'Neon Main Stage',
    category: 'Live Music',
    blurb: 'Headliner indie synth-pop set starts at 20:30. Soundcheck live now!',
    pos: Offset(0.50, 0.16),
    awningA: Color(0xFF8B2CF5),
    awningB: Color(0xFF00E5FF),
    offerings: [
      (item: '20:30 · Midnight Cassette (Live)', priceLabel: 'STAGE', price: 0),
      (item: '21:45 · Electric Lotus', priceLabel: 'STAGE', price: 0),
    ],
  ),
  _VenueStall(
    id: 'silent_disco',
    name: 'Silent Disco Tent',
    category: 'Activity',
    blurb: 'Grab glowing wireless headphones — 3 live DJ channels.',
    pos: Offset(0.22, 0.68),
    awningA: Color(0xFFE04B7A),
    awningB: Color(0xFFFFE5EE),
    offerings: [
      (item: 'Wireless Headphone Pass', priceLabel: 'FREE', price: 0),
      (item: 'Squad Dance Quest Step', priceLabel: '+40 XP', price: 0),
    ],
  ),
  _VenueStall(
    id: 'pixel_arcade',
    name: 'Pixel Arcade Booth',
    category: 'Games',
    blurb: '2-player retro co-op cabinets — team up with a stranger!',
    pos: Offset(0.76, 0.74),
    awningA: Color(0xFF2FA866),
    awningB: Color(0xFFE8FFF0),
    offerings: [
      (item: 'Co-op Arcade Run', priceLabel: 'FREE', price: 0),
      (item: 'Pixel Sticker Pack', priceLabel: '₹80', price: 80),
    ],
  ),
  _VenueStall(
    id: 'fairy_arch',
    name: 'Fairy Lights Arch',
    category: 'Meetup Point',
    blurb: 'Official Solo-to-Squad meetup landmark & Polaroid memory wall.',
    pos: Offset(0.50, 0.84),
    awningA: Color(0xFFFFB703),
    awningB: Color(0xFFFFF8D6),
    offerings: [
      (item: 'Squad Check-in Landmark', priceLabel: 'MEETUP', price: 0),
      (item: 'Polaroid Memory Snap', priceLabel: 'FREE', price: 0),
    ],
  ),
];

/// Gamified, pixel-art virtual event venue with customizable pixel avatar,
/// interactive stalls, product/activity previews, bookmarks & social exploration.
class PixelWorldScreen extends StatefulWidget {
  const PixelWorldScreen({super.key});

  @override
  State<PixelWorldScreen> createState() => _PixelWorldScreenState();
}

class _PixelWorldScreenState extends State<PixelWorldScreen> {
  PixelAvatarConfig _avatar = const PixelAvatarConfig();
  Offset _playerPos = const Offset(0.50, 0.54);
  bool _nightMode = true;
  int _walkFrame = 0;
  Set<String> get _bookmarks => StoreScope.read(context).venueBookmarks;

  // Live: other real people walking around this venue right now.
  RealtimeChannel? _presence;
  Live? _live;
  List<Map<String, dynamic>> _others = const [];
  bool _initDone = false;
  String _venueEvent = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initDone) return;
    _initDone = true;
    final store = StoreScope.read(context);
    _avatar = PixelAvatarConfig.fromJson(store.avatarJson);
    final l = _live = store.live;
    if (l != null) {
      _venueEvent = store.focusEventId;
      _presence = l.venuePresence(_venueEvent, (others) {
        if (mounted) setState(() => _others = others);
      });
      Future<void>.delayed(const Duration(milliseconds: 600), _track);
    }
  }

  void _track() {
    final ch = _presence;
    if (ch == null || !mounted) return;
    final store = StoreScope.read(context);
    ch.track({
      'id': store.me.id,
      'name': store.me.firstName.isEmpty ? 'Guest' : store.me.firstName,
      'x': _playerPos.dx,
      'y': _playerPos.dy,
      'avatar': _avatar.toJson(),
    });
  }
  String? _speechBubble;
  String? _speechTargetId;
  Timer? _bubbleTimer;

  static const _npcSpots = [
    Offset(0.36, 0.34),
    Offset(0.64, 0.36),
    Offset(0.38, 0.62),
    Offset(0.64, 0.64),
    Offset(0.50, 0.32),
  ];

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    final ch = _presence;
    if (ch != null) {
      ch.untrack();
      _live?.db.removeChannel(ch);
    }
    super.dispose();
  }

  void _moveTo(Offset target) {
    setState(() {
      _playerPos = Offset(target.dx.clamp(0.08, 0.92), target.dy.clamp(0.12, 0.90));
      _walkFrame = 1 - _walkFrame;
    });
    _track();
  }

  void _nudge(double dx, double dy) => _moveTo(Offset(_playerPos.dx + dx, _playerPos.dy + dy));

  void _say(String id, String line) {
    _bubbleTimer?.cancel();
    setState(() {
      _speechTargetId = id;
      _speechBubble = line;
    });
    _bubbleTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _speechBubble = null);
    });
  }

  void _openCustomizer() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AhColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          void update(PixelAvatarConfig next) {
            setState(() => _avatar = next);
            setSheet(() {});
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.md, AhSpace.page, AhSpace.lg),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Expanded(child: ComicTitle('Customize character', style: AhText.title)),
                  AhButton(
                    label: 'Random',
                    compact: true,
                    expand: false,
                    variant: AhButtonVariant.secondary,
                    onPressed: () async {
                      final r = Random();
                      update(PixelAvatarConfig(
                        hairStyle: r.nextInt(PixelAvatarConfig.hairStyleNames.length),
                        hairColorIndex: r.nextInt(PixelAvatarConfig.hairColors.length),
                        skinIndex: r.nextInt(PixelAvatarConfig.skinTones.length),
                        outfitStyle: r.nextInt(PixelAvatarConfig.outfitStyleNames.length),
                        outfitColorIndex: r.nextInt(PixelAvatarConfig.outfitColors.length),
                        shoeColorIndex: r.nextInt(PixelAvatarConfig.shoeColors.length),
                      ));
                    },
                  ),
                ]),
                const SizedBox(height: AhSpace.md),
                Container(
                  padding: const EdgeInsets.all(AhSpace.md),
                  decoration: BoxDecoration(
                    color: _nightMode ? const Color(0xFF231942) : const Color(0xFFE9F5DB),
                    borderRadius: AhRadius.lgAll,
                    border: Border.all(color: AhColors.ink, width: AhStroke.regular),
                  ),
                  child: PixelAvatarSprite(config: _avatar, size: 78, walkFrame: _walkFrame),
                ),
                const SizedBox(height: AhSpace.md),
                _CustomizerRow(
                  label: 'HAIR',
                  value: PixelAvatarConfig.hairStyleNames[_avatar.hairStyle],
                  onPrev: () => update(_avatar.copyWith(
                      hairStyle: (_avatar.hairStyle - 1 + PixelAvatarConfig.hairStyleNames.length) %
                          PixelAvatarConfig.hairStyleNames.length)),
                  onNext: () => update(_avatar.copyWith(
                      hairStyle: (_avatar.hairStyle + 1) % PixelAvatarConfig.hairStyleNames.length)),
                  swatches: PixelAvatarConfig.hairColors,
                  selectedSwatch: _avatar.hairColorIndex,
                  onSwatch: (i) => update(_avatar.copyWith(hairColorIndex: i)),
                ),
                const SizedBox(height: AhSpace.sm),
                _CustomizerRow(
                  label: 'FACE',
                  value: 'Tone ${_avatar.skinIndex + 1}',
                  swatches: PixelAvatarConfig.skinTones,
                  selectedSwatch: _avatar.skinIndex,
                  onSwatch: (i) => update(_avatar.copyWith(skinIndex: i)),
                ),
                const SizedBox(height: AhSpace.sm),
                _CustomizerRow(
                  label: 'CLOTHES',
                  value: PixelAvatarConfig.outfitStyleNames[_avatar.outfitStyle],
                  onPrev: () => update(_avatar.copyWith(
                      outfitStyle: (_avatar.outfitStyle - 1 + PixelAvatarConfig.outfitStyleNames.length) %
                          PixelAvatarConfig.outfitStyleNames.length)),
                  onNext: () => update(_avatar.copyWith(
                      outfitStyle: (_avatar.outfitStyle + 1) % PixelAvatarConfig.outfitStyleNames.length)),
                  swatches: PixelAvatarConfig.outfitColors,
                  selectedSwatch: _avatar.outfitColorIndex,
                  onSwatch: (i) => update(_avatar.copyWith(outfitColorIndex: i)),
                ),
                const SizedBox(height: AhSpace.sm),
                _CustomizerRow(
                  label: 'SHOES',
                  value: 'Pair ${_avatar.shoeColorIndex + 1}',
                  swatches: PixelAvatarConfig.shoeColors,
                  selectedSwatch: _avatar.shoeColorIndex,
                  onSwatch: (i) => update(_avatar.copyWith(shoeColorIndex: i)),
                ),
                const SizedBox(height: AhSpace.md),
                AhButton(
                  label: 'Enter venue',
                  onPressed: () async => Navigator.of(ctx).pop(),
                ),
              ]),
            ),
          );
        },
      ),
    ).whenComplete(() {
      if (!mounted) return;
      StoreScope.read(context).saveAvatar(_avatar.toJson());
      _track();
    });
  }

  void _openStall(_VenueStall stall) {
    _moveTo(Offset(stall.pos.dx, (stall.pos.dy + 0.11).clamp(0.16, 0.90)));
    final store = StoreScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AhColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final saved = _bookmarks.contains(stall.id);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.md, AhSpace.page, AhSpace.lg),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(stall.category.toUpperCase(), style: AhText.overline),
                      ComicTitle(stall.name, style: AhText.title),
                    ]),
                  ),
                  AhButton(
                    label: saved ? 'Saved ★' : 'Bookmark',
                    compact: true,
                    expand: false,
                    variant: saved ? AhButtonVariant.primary : AhButtonVariant.secondary,
                    onPressed: () async {
                      StoreScope.read(context).toggleBookmark(stall.id);
                      setState(() {});
                      setSheet(() {});
                    },
                  ),
                ]),
                const SizedBox(height: AhSpace.xs),
                Text(stall.blurb, style: AhText.body),
                const SizedBox(height: AhSpace.md),
                const SectionHeader('Preview products & activities'),
                const SizedBox(height: AhSpace.xs),
                for (final o in stall.offerings) ...[
                  AhCard(
                    padding: const EdgeInsets.symmetric(horizontal: AhSpace.sm, vertical: AhSpace.xs),
                    child: Row(children: [
                      Expanded(child: Text(o.item, style: AhText.bodyStrong)),
                      AhPill(o.priceLabel, tone: o.price > 0 ? PillTone.lime : PillTone.neutral),
                      if (o.price > 0) ...[
                        const SizedBox(width: 6),
                        AhButton(
                          label: 'Pay',
                          compact: true,
                          expand: false,
                          onPressed: () async {
                            final err = store.offline.payOffline(merchant: stall.name, amount: o.price);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(err ?? 'Pre-ordered ${o.item} via Offline Wallet!')),
                              );
                            }
                          },
                        ),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 6),
                ],
              ]),
            ),
          );
        },
      ),
    );
  }

  void _openAttendee(Student other, Offset spot) {
    _moveTo(Offset((spot.dx - 0.06).clamp(0.1, 0.9), spot.dy));
    final store = StoreScope.read(context);
    final match = store.engine.compatibility(store.me, other);
    final pct = (match.score * 100).round();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AhColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.md, AhSpace.page, AhSpace.lg),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              PixelAvatarSprite(config: PixelAvatarConfig.forSeed(other.id), size: 52),
              const SizedBox(width: AhSpace.sm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ComicTitle(other.name, style: AhText.title),
                  Text('${other.course} · Year ${other.year} · $pct% match', style: AhText.caption),
                ]),
              ),
            ]),
            const SizedBox(height: AhSpace.sm),
            Wrap(spacing: 6, runSpacing: 6, children: [
              AhPill(other.energy.label, tone: PillTone.lime),
              for (final r in match.reasons.take(2)) AhPill(r.text, tone: PillTone.neutral),
            ]),
            const SizedBox(height: AhSpace.md),
            Row(children: [
              Expanded(
                child: AhButton(
                  label: 'Wave 👋',
                  compact: true,
                  onPressed: () async {
                    store.wave(other.id);
                    Navigator.of(ctx).pop();
                    _say(other.id, 'Hey! See you at the Indie Stage?');
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AhButton(
                  label: 'Say hi',
                  compact: true,
                  variant: AhButtonVariant.secondary,
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    _say(other.id, 'Love your pixel avatar! Grabbing Dough Bites?');
                  },
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final liveIds = {for (final o in _others) o['id']};
    final peers = store.engine.students.values
        .where((s) => s.id != store.me.id && !liveIds.contains(s.id))
        .take(_npcSpots.length)
        .toList();

    return PageScaffold(
      title: 'Pixel Venue',
      child: Column(children: [
        // Top controls bar
        Padding(
          padding: const EdgeInsets.fromLTRB(AhSpace.page, 0, AhSpace.page, AhSpace.xs),
          child: Row(children: [
            GestureDetector(
              onTap: _openCustomizer,
              child: const AhPill('Avatar', icon: Icons.face_retouching_natural_rounded, tone: PillTone.lime),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => setState(() => _nightMode = !_nightMode),
              child: AhPill(
                _nightMode ? 'Neon Night' : 'Garden Day',
                icon: _nightMode ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                tone: PillTone.neutral,
              ),
            ),
            const Spacer(),
            AhPill('★ ${_bookmarks.length} saved', tone: PillTone.lime),
          ]),
        ),
        // Interactive pixel-art map
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AhSpace.page),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return ClipRRect(
                  borderRadius: AhRadius.lgAll,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AhColors.ink, width: AhStroke.regular),
                      borderRadius: AhRadius.lgAll,
                    ),
                    child: GestureDetector(
                      onTapDown: (d) => _moveTo(Offset(d.localPosition.dx / w, d.localPosition.dy / h)),
                      child: Stack(children: [
                        // Ground, paths, fairy lights, picnic blanket
                        Positioned.fill(
                          child: CustomPaint(painter: _PixelVenueMapPainter(nightMode: _nightMode)),
                        ),
                        // Interactive stalls
                        for (final stall in _stalls)
                          Positioned(
                            left: (stall.pos.dx * w - 46).clamp(4.0, w - 96),
                            top: (stall.pos.dy * h - 34).clamp(4.0, h - 72),
                            child: GestureDetector(
                              onTap: () => _openStall(stall),
                              child: _PixelStallWidget(
                                stall: stall,
                                bookmarked: _bookmarks.contains(stall.id),
                                nightMode: _nightMode,
                              ),
                            ),
                          ),
                        // Nearby pixel attendees
                        for (var i = 0; i < peers.length; i++)
                          Positioned(
                            left: (_npcSpots[i].dx * w - 22).clamp(4.0, w - 48),
                            top: (_npcSpots[i].dy * h - 34).clamp(4.0, h - 64),
                            child: GestureDetector(
                              onTap: () => _openAttendee(peers[i], _npcSpots[i]),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                if (_speechBubble != null && _speechTargetId == peers[i].id)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 2),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: AhColors.ink, width: 1.5),
                                    ),
                                    child: Text(_speechBubble!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '< ${peers[i].firstName} >',
                                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                PixelAvatarSprite(config: PixelAvatarConfig.forSeed(peers[i].id), size: 30),
                              ]),
                            ),
                          ),
                        // Real people at this venue right now (live presence)
                        for (final o in _others)
                          AnimatedPositioned(
                            key: ValueKey('live_${o['id']}'),
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOut,
                            left: (((o['x'] as num?)?.toDouble() ?? 0.5) * w - 22).clamp(4.0, w - 48),
                            top: (((o['y'] as num?)?.toDouble() ?? 0.5) * h - 34).clamp(4.0, h - 64),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AhColors.cyan,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AhColors.ink, width: 1.2),
                                ),
                                child: Text(
                                  '${o['name'] ?? 'Guest'}'.toUpperCase(),
                                  style: const TextStyle(color: AhColors.ink, fontSize: 9, fontWeight: FontWeight.w900),
                                ),
                              ),
                              PixelAvatarSprite(
                                  config: PixelAvatarConfig.fromJson(
                                      o['avatar'] is Map ? Map<String, dynamic>.from(o['avatar'] as Map) : null),
                                  size: 34),
                            ]),
                          ),
                        // Player's customizable pixel avatar
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOut,
                          left: (_playerPos.dx * w - 24).clamp(4.0, w - 52),
                          top: (_playerPos.dy * h - 40).clamp(4.0, h - 68),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: AhColors.lime,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AhColors.ink, width: 1.2),
                              ),
                              child: Text(
                                store.me.firstName.isEmpty ? 'YOU' : store.me.firstName.toUpperCase(),
                                style: const TextStyle(color: AhColors.ink, fontSize: 9, fontWeight: FontWeight.w900),
                              ),
                            ),
                            PixelAvatarSprite(config: _avatar, size: 36, walkFrame: _walkFrame),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Bottom bookmarks strip + D-pad
        Padding(
          padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.md),
          child: Row(children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final stall in _stalls.where((s) => _bookmarks.contains(s.id)))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => _openStall(stall),
                        child: AhPill('★ ${stall.name}', tone: PillTone.lime),
                      ),
                    ),
                  if (_bookmarks.isEmpty) Text('Tap any stall to preview & bookmark', style: AhText.caption),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            // Compact D-pad
            Row(mainAxisSize: MainAxisSize.min, children: [
              _DpadBtn(Icons.arrow_left_rounded, () => _nudge(-0.08, 0)),
              Column(mainAxisSize: MainAxisSize.min, children: [
                _DpadBtn(Icons.arrow_drop_up_rounded, () => _nudge(0, -0.08)),
                _DpadBtn(Icons.arrow_drop_down_rounded, () => _nudge(0, 0.08)),
              ]),
              _DpadBtn(Icons.arrow_right_rounded, () => _nudge(0.08, 0)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _DpadBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _DpadBtn(this.icon, this.onTap);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: AhColors.card,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AhColors.ink, width: 1.5),
          ),
          child: Icon(icon, size: 18, color: AhColors.ink),
        ),
      );
}

class _PixelStallWidget extends StatelessWidget {
  final _VenueStall stall;
  final bool bookmarked;
  final bool nightMode;
  const _PixelStallWidget({required this.stall, required this.bookmarked, required this.nightMode});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Stack(clipBehavior: Clip.none, children: [
        // Striped pixel awning + booth body
        Container(
          width: 88,
          decoration: BoxDecoration(
            color: nightMode ? const Color(0xFF2B1D4A) : const Color(0xFFFFF4DC),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AhColors.ink, width: 2),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), offset: const Offset(2, 3))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Striped roof
            SizedBox(
              height: 14,
              child: Row(children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Container(
                      color: i.isEven ? stall.awningA : stall.awningB,
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                stall.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: nightMode ? Colors.white : AhColors.ink,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ),
          ]),
        ),
        if (bookmarked)
          Positioned(
            right: -6,
            top: -8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AhColors.lime,
                shape: BoxShape.circle,
                border: Border.all(color: AhColors.ink, width: 1.5),
              ),
              child: const Icon(Icons.star_rounded, size: 12, color: AhColors.ink),
            ),
          ),
      ]),
    ]);
  }
}

class _PixelVenueMapPainter extends CustomPainter {
  final bool nightMode;
  _PixelVenueMapPainter({required this.nightMode});

  @override
  void paint(Canvas canvas, Size size) {
    // Base ground
    final ground = nightMode ? const Color(0xFF1F1633) : const Color(0xFF56A64B);
    final pathColor = nightMode ? const Color(0xFF31224F) : const Color(0xFFC2956B);
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);

    // Pixel-grid grass/floor texture
    final tile = 16.0;
    final speckle = Paint()..color = (nightMode ? const Color(0xFF291D42) : const Color(0xFF4B9441));
    for (double y = 0; y < size.height; y += tile) {
      for (double x = 0; x < size.width; x += tile) {
        if (((x ~/ tile) + (y ~/ tile)).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, tile / 2, tile / 2), speckle);
        }
      }
    }

    // Cross paths through the festival square
    final pPaint = Paint()..color = pathColor;
    canvas.drawRect(Rect.fromLTWH(size.width * 0.42, 0, size.width * 0.16, size.height), pPaint);
    canvas.drawRect(Rect.fromLTWH(0, size.height * 0.46, size.width, size.height * 0.12), pPaint);

    // Red-and-white checkered picnic blanket (like Witchbrook ref!)
    final bx = size.width * 0.72;
    final by = size.height * 0.57;
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 5; c++) {
        canvas.drawRect(
          Rect.fromLTWH(bx + c * 8, by + r * 8, 8, 8),
          Paint()..color = (r + c).isEven ? const Color(0xFFE04B4B) : Colors.white,
        );
      }
    }

    // Glowing neon stars / fairy lights
    final bulbColors = [
      const Color(0xFFFF6EC7),
      const Color(0xFF00E5FF),
      const Color(0xFFC8F542),
      const Color(0xFFFFB703),
    ];
    for (var i = 0; i < 10; i++) {
      final lx = size.width * (0.08 + i * 0.09);
      final ly = size.height * 0.28 + sin(i * 0.8) * 6;
      canvas.drawRect(
        Rect.fromCenter(center: Offset(lx, ly), width: 6, height: 6),
        Paint()..color = bulbColors[i % bulbColors.length],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PixelVenueMapPainter old) => old.nightMode != nightMode;
}

class _CustomizerRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final List<Color> swatches;
  final int selectedSwatch;
  final ValueChanged<int> onSwatch;

  const _CustomizerRow({
    required this.label,
    required this.value,
    this.onPrev,
    this.onNext,
    required this.swatches,
    required this.selectedSwatch,
    required this.onSwatch,
  });

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SizedBox(width: 68, child: Text(label, style: AhText.overline)),
      if (onPrev != null && onNext != null) ...[
        GestureDetector(onTap: onPrev, child: const Icon(Icons.chevron_left_rounded)),
        SizedBox(width: 66, child: Text(value, textAlign: TextAlign.center, style: AhText.caption)),
        GestureDetector(onTap: onNext, child: const Icon(Icons.chevron_right_rounded)),
      ],
      const Spacer(),
      for (var i = 0; i < swatches.length; i++)
        GestureDetector(
          onTap: () => onSwatch(i),
          child: Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(left: 5),
            decoration: BoxDecoration(
              color: swatches[i],
              shape: BoxShape.circle,
              border: Border.all(
                color: i == selectedSwatch ? AhColors.ink : Colors.black26,
                width: i == selectedSwatch ? 2.5 : 1,
              ),
            ),
          ),
        ),
    ]);
  }
}
