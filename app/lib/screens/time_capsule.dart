import 'dart:typed_data';

import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/store.dart';
import '../widgets/common.dart';

class _CapsuleEntry {
  final String id;
  final String eventTitle;
  final String dateLabel;
  final String monthKey; // 'Dec 2026' | 'Nov 2026' | 'Oct 2026'
  final String venue;
  final String squadName;
  final List<String> peopleMet;
  final String quote;
  final String personalMoment;
  final int photoCount;
  final int videoCount;
  final Color accent;
  final bool fromLiveSession;
  final Uint8List? photoBytes;

  const _CapsuleEntry({
    required this.id,
    required this.eventTitle,
    required this.dateLabel,
    required this.monthKey,
    required this.venue,
    required this.squadName,
    required this.peopleMet,
    required this.quote,
    required this.personalMoment,
    required this.photoCount,
    required this.videoCount,
    required this.accent,
    this.fromLiveSession = false,
    this.photoBytes,
  });
}

/// Time Capsule — Event Memory Preservation.
/// Automatically collects event memories, check-ins, people met, conversations,
/// and personal moments into interactive Monthly & Yearly recaps with periodic
/// nostalgia reminders and 1-tap reconnection.
class TimeCapsuleScreen extends StatefulWidget {
  const TimeCapsuleScreen({super.key});

  @override
  State<TimeCapsuleScreen> createState() => _TimeCapsuleScreenState();
}

class _TimeCapsuleScreenState extends State<TimeCapsuleScreen> {
  bool _yearly = false; // false = Monthly Recap, true = Yearly Recap
  bool _remindersEnabled = true;
  final Set<String> _reconnected = {};
  final List<_CapsuleEntry> _customEntries = [];
  final _noteCtrl = TextEditingController();

  static const _archive = [
    _CapsuleEntry(
      id: 'cap_neon',
      eventTitle: 'Neon Nights Fest',
      dateLabel: '14 Dec 2026',
      monthKey: 'Dec 2026',
      venue: 'Main Lawn · Fairy Lights Arch',
      squadName: 'Midnight Sparks',
      peopleMet: ['Riya Sharma', 'Kabir Nair', 'Ananya Iyer'],
      quote: '“We all showed up solo at 7 PM and closed the Silent Disco together at midnight.”',
      personalMoment: 'Checked in at Gate 2, completed all 5 collaborative quest steps & snapped Polaroids.',
      photoCount: 12,
      videoCount: 3,
      accent: AhColors.limeSoft,
    ),
    _CapsuleEntry(
      id: 'cap_openmic',
      eventTitle: 'Rooftop Acoustic Open Mic',
      dateLabel: '22 Nov 2026',
      monthKey: 'Nov 2026',
      venue: 'Student Union Terrace',
      squadName: 'Velvet Chords',
      peopleMet: ['Dev Kulkarni', 'Zara Khan'],
      quote: '“You both love indie acoustic sets — ended up swapping playlists for an hour.”',
      personalMoment: 'First time performing a 2-minute spoken word piece with squad cheering from the front row.',
      photoCount: 7,
      videoCount: 2,
      accent: AhColors.cyanSoft,
    ),
    _CapsuleEntry(
      id: 'cap_hack',
      eventTitle: 'Midnight Campus Hackathon',
      dateLabel: '10 Oct 2026',
      monthKey: 'Oct 2026',
      venue: 'Innovation Hub · Floor 3',
      squadName: 'Late Night Shippers',
      peopleMet: ['Arjun Mehta', 'Priya Nair', 'Riya Sharma'],
      quote: '“3 AM chai run after our demo finally compiled on the first try.”',
      personalMoment: 'Won Best Social Impact prototype and unlocked the Night Owl badge.',
      photoCount: 9,
      videoCount: 1,
      accent: AhColors.pinkSoft,
    ),
  ];

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  List<_CapsuleEntry> _buildTimeline(AppStore store) {
    final liveEntries = <_CapsuleEntry>[];
    for (final s in store.progress.stamps) {
      liveEntries.add(_CapsuleEntry(
        id: 'stamp_${s.eventId}',
        eventTitle: s.eventTitle,
        dateLabel: 'Today',
        monthKey: 'Dec 2026',
        venue: store.event(s.eventId).venue,
        squadName: s.squadName ?? 'Your Squad',
        peopleMet: s.peopleMet.isEmpty ? ['Squadmates'] : s.peopleMet,
        quote: store.memories.isNotEmpty
            ? '“${store.memories.first.text}”'
            : '“Unlocked ${s.collectible ?? "a new memory"} together.”',
        personalMoment: 'Preserved automatically from your live check-in & Memory Wall.',
        photoCount: store.memories.where((m) => m.hasPhoto).length + 2,
        videoCount: 1,
        accent: AhColors.limeSoft,
        fromLiveSession: true,
      ));
    }

    final all = [..._customEntries, ...liveEntries, ..._archive];
    if (_yearly) return all;
    return all.where((e) => e.monthKey == 'Dec 2026').toList();
  }

  void _openAddMoment(AppStore store) {
    Uint8List? pickedPhoto;
    final picker = ImagePicker();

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
          Future<void> pick(ImageSource src) async {
            try {
              final x = await picker.pickImage(source: src, maxWidth: 1200, imageQuality: 82);
              if (x == null) return;
              final bytes = await x.readAsBytes();
              setSheet(() => pickedPhoto = bytes);
            } catch (_) {}
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AhSpace.page,
                AhSpace.md,
                AhSpace.page,
                MediaQuery.viewInsetsOf(ctx).bottom + AhSpace.lg,
              ),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                ComicTitle('Seal a memory', style: AhText.title),
                const SizedBox(height: AhSpace.xs),
                Text('Attach a photo and a personal note into your December Time Capsule.',
                    style: AhText.secondary),
                const SizedBox(height: AhSpace.sm),
                Row(children: [
                  Expanded(
                    child: AhButton(
                      label: 'Camera',
                      compact: true,
                      icon: Icons.camera_alt_rounded,
                      variant: AhButtonVariant.secondary,
                      onPressed: () => pick(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AhButton(
                      label: 'Gallery',
                      compact: true,
                      icon: Icons.photo_library_rounded,
                      variant: AhButtonVariant.secondary,
                      onPressed: () => pick(ImageSource.gallery),
                    ),
                  ),
                ]),
                if (pickedPhoto != null) ...[
                  const SizedBox(height: AhSpace.sm),
                  ClipRRect(
                    borderRadius: AhRadius.mdAll,
                    child: Image.memory(pickedPhoto!, height: 150, width: double.infinity, fit: BoxFit.cover),
                  ),
                ],
                const SizedBox(height: AhSpace.sm),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Best acoustic encore with Kabir & Riya under the fairy lights…',
                  ),
                ),
                const SizedBox(height: AhSpace.md),
                AhButton(
                  label: 'Save to Time Capsule',
                  onPressed: () async {
                    final txt = _noteCtrl.text.trim();
                    if (txt.isEmpty && pickedPhoto == null) return;
                    setState(() {
                      _customEntries.insert(
                        0,
                        _CapsuleEntry(
                          id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                          eventTitle: store.event(store.focusEventId).title,
                          dateLabel: 'Just now',
                          monthKey: 'Dec 2026',
                          venue: store.event(store.focusEventId).venue,
                          squadName: store.squad?.name ?? 'Personal Capsule',
                          peopleMet: store.squad != null
                              ? [for (final m in store.squad!.others(store.me.id)) m.name]
                              : const ['Riya Sharma'],
                          quote: txt.isNotEmpty ? '“$txt”' : '“Captured a live moment at the venue!”',
                          personalMoment: 'Sealed personally in your Time Capsule.',
                          photoCount: pickedPhoto != null ? 1 : 0,
                          videoCount: 0,
                          accent: AhColors.cyanSoft,
                          fromLiveSession: true,
                          photoBytes: pickedPhoto,
                        ),
                      );
                    });
                    _noteCtrl.clear();
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final entries = _buildTimeline(store);
    final totalPhotos = entries.fold<int>(0, (sum, e) => sum + e.photoCount);
    final totalVideos = entries.fold<int>(0, (sum, e) => sum + e.videoCount);
    final uniquePeople = {for (final e in entries) ...e.peopleMet};

    return PageScaffold(
      title: 'Time Capsule',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
        children: [
          // Monthly vs Yearly Recap Switcher
          Wrap(spacing: 8, runSpacing: 6, children: [
            GestureDetector(
              onTap: () => setState(() => _yearly = false),
              child: AhPill('Monthly · Dec 2026', tone: !_yearly ? PillTone.lime : PillTone.neutral),
            ),
            GestureDetector(
              onTap: () => setState(() => _yearly = true),
              child: AhPill('2026 Yearly Recap', tone: _yearly ? PillTone.lime : PillTone.neutral),
            ),
          ]),
          const SizedBox(height: AhSpace.md),

          // Personalized Memory Compilation Hero Card
          AhCard(
            color: const Color(0xFF1F1633),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                AhPill(_yearly ? '2026 WRAPPED' : 'DECEMBER RECAP', tone: PillTone.lime),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${entries.length} EVENT(S) PRESERVED',
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: AhText.overline.copyWith(color: AhColors.lime),
                  ),
                ),
              ]),
              const SizedBox(height: AhSpace.sm),
              Text(
                _yearly
                    ? 'Your Year After Hours'
                    : 'December Memories Worth Revisiting',
                style: AhText.heading.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                '${uniquePeople.length} people met · $totalPhotos photos · $totalVideos videos · ${store.progress.xp} XP earned',
                style: AhText.caption.copyWith(color: Colors.white70),
              ),
              const SizedBox(height: AhSpace.sm),
              AhButton(
                label: 'Seal a new moment',
                compact: true,
                icon: Icons.auto_awesome_rounded,
                onPressed: () async => _openAddMoment(store),
              ),
            ]),
          ),
          const SizedBox(height: AhSpace.md),

          // Periodic Nostalgia Reminder Card
          AhCard(
            color: AhColors.limeSoft,
            child: Row(children: [
              const Icon(Icons.notifications_active_rounded, color: AhColors.ink, size: 24),
              const SizedBox(width: AhSpace.sm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ON THIS DAY REMINDERS', style: AhText.overline),
                  Text(
                    _remindersEnabled
                        ? 'Periodic nudges active · Next: "1 month since Neon Nights Fest"'
                        : 'Nostalgia reminders paused',
                    style: AhText.caption,
                  ),
                ]),
              ),
              Switch(
                value: _remindersEnabled,
                activeThumbColor: AhColors.ink,
                activeTrackColor: AhColors.lime,
                onChanged: (v) => setState(() => _remindersEnabled = v),
              ),
            ]),
          ),
          const SizedBox(height: AhSpace.lg),

          // Interactive Memory Timeline
          SectionHeader(_yearly ? '2026 memory timeline' : 'December timeline'),
          const SizedBox(height: AhSpace.sm),
          for (final entry in entries) ...[
            _TimelineCard(
              entry: entry,
              reconnected: _reconnected,
              onReconnect: (person) {
                setState(() => _reconnected.add(person));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Sent a "Remember ${entry.eventTitle}?" wave to $person!')),
                );
              },
            ),
            const SizedBox(height: AhSpace.sm),
          ],
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  final _CapsuleEntry entry;
  final Set<String> reconnected;
  final ValueChanged<String> onReconnect;

  const _TimelineCard({
    required this.entry,
    required this.reconnected,
    required this.onReconnect,
  });

  @override
  Widget build(BuildContext context) {
    return AhCard(
      color: entry.accent,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AhPill(entry.dateLabel, tone: PillTone.neutral),
          const SizedBox(width: 6),
          if (entry.fromLiveSession) const AhPill('LIVE', tone: PillTone.lime),
          const Spacer(),
          Text('📷 ${entry.photoCount}  🎬 ${entry.videoCount}', style: AhText.caption),
        ]),
        const SizedBox(height: AhSpace.xs),
        Text(entry.eventTitle, style: AhText.heading),
        Text('${entry.venue} · Squad: ${entry.squadName}', style: AhText.caption),
        if (entry.photoBytes != null) ...[
          const SizedBox(height: AhSpace.xs),
          ClipRRect(
            borderRadius: AhRadius.mdAll,
            child: Image.memory(entry.photoBytes!, height: 170, width: double.infinity, fit: BoxFit.cover),
          ),
        ],
        const SizedBox(height: AhSpace.xs),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AhSpace.sm),
          decoration: BoxDecoration(
            color: AhColors.card,
            borderRadius: AhRadius.mdAll,
            border: Border.all(color: AhColors.ink, width: 1.5),
          ),
          child: Text(entry.quote, style: AhText.bodyStrong),
        ),
        const SizedBox(height: AhSpace.xs),
        Text(entry.personalMoment, style: AhText.secondary),
        const SizedBox(height: AhSpace.sm),
        Text('PEOPLE YOU MET — TAP TO RECONNECT', style: AhText.overline),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final person in entry.peopleMet)
            GestureDetector(
              onTap: () => onReconnect(person),
              child: AhPill(
                reconnected.contains(person) ? '$person · Sent ✓' : '$person 👋',
                tone: reconnected.contains(person) ? PillTone.lime : PillTone.neutral,
              ),
            ),
        ]),
      ]),
    );
  }
}
