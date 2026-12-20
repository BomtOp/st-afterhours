import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:flutter/widgets.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show PostgresChangeEvent;

import 'live.dart';
import 'offline_hub.dart';

/// Where a post-event connection stands. Contact details are only shown at
/// [mutual]: nothing is shared automatically.
enum ExchangeState { none, asked, mutual, declined }

class ChatLine {
  final String fromId;
  final String text;
  final bool copilot;
  final int? id;
  ChatLine(this.fromId, this.text, {this.copilot = false, this.id});
}

class Memory {
  final String byId;
  final String text;
  final MemoryKind kind;

  /// A camera photo: bytes on this device, or a URL in live mode.
  final Uint8List? bytes;
  final String? photoUrl;
  final int? id;
  Memory(this.byId, this.text, this.kind, {this.bytes, this.photoUrl, this.id});
  bool get hasPhoto => bytes != null || photoUrl != null;
}

enum MemoryKind { note, photo, highlight }

class Squad {
  final String id;
  final String name;
  final Event event;
  final List<Student> members;
  final double cohesion;
  final List<String> sharedInterests;
  final String meetupPoint;
  final String meetupCode;
  final DateTime meetupAt;
  final Set<String> arrived = {};

  /// Members sharing a temporary location. Opt-in, per person.
  final Set<String> sharingLocation = {};
  final List<ChatLine> chat = [];
  Squad({
    required this.id,
    required this.name,
    required this.event,
    required this.members,
    required this.cohesion,
    required this.sharedInterests,
    required this.meetupPoint,
    required this.meetupCode,
    required this.meetupAt,
  });

  List<Student> others(String meId) => members.where((m) => m.id != meId).toList();
  int get percent => (cohesion * 100).round();
}

/// A burst-worthy moment the UI should celebrate once.
class Celebration {
  final String word;
  final String title;
  final String detail;
  Celebration(this.word, this.title, this.detail);
}

/// One turn in the ask-the-copilot chat.
class CopilotTurn {
  final bool fromMe;
  final String text;
  final bool offline;
  CopilotTurn(this.fromMe, this.text, {this.offline = false});
}

/// Live aggregates for the organiser dashboard.
class OrganiserStats {
  final int registered, solo, checkedIn, squads, inSquads, soloInSquads, arrived;
  final int questsStarted, questsFinished, mutualWaves, connections, memories, messages;
  final Map<String, int> stepCounts;
  const OrganiserStats({
    required this.registered,
    required this.solo,
    required this.checkedIn,
    required this.squads,
    required this.inSquads,
    required this.soloInSquads,
    required this.arrived,
    required this.questsStarted,
    required this.questsFinished,
    required this.mutualWaves,
    required this.connections,
    required this.memories,
    required this.messages,
    required this.stepCounts,
  });

  factory OrganiserStats.fromJson(Map<String, dynamic> j) {
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return OrganiserStats(
      registered: n('registered'),
      solo: n('solo'),
      checkedIn: n('checked_in'),
      squads: n('squads'),
      inSquads: n('in_squads'),
      soloInSquads: n('solo_in_squads'),
      arrived: n('arrived'),
      questsStarted: n('quests_started'),
      questsFinished: n('quests_finished'),
      mutualWaves: n('mutual_waves'),
      connections: n('connections'),
      memories: n('memories'),
      messages: n('messages'),
      stepCounts: {
        for (final e in ((j['step_counts'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).toInt()
      },
    );
  }
}

/// The six beats of the demo story, in order.
enum StoryBeat {
  problem('The problem', 'Going alone'),
  discovery('Discovery', 'Find the night'),
  connection('Connection', 'Find my people'),
  squad('Squad', 'Join a squad'),
  adventure('Adventure', 'Finish the quest'),
  afterstory('Afterstory', 'Stay connected');

  final String title;
  final String action;
  const StoryBeat(this.title, this.action);
}

/// App state. Offline it runs the seeded demo, with timers standing in for
/// other people. With [live] set, every action goes to Supabase and other
/// people's actions arrive over realtime.
class AppStore extends ChangeNotifier {
  AppStore({this.simulate = true, this.live, World? world}) : _world = world ?? Seed.world {
    offline.addListener(notifyListeners);
    _build();
    offline.hydrate();
  }

  /// Offline-first resilience hub (cached events/squad, BLE mesh, offline QR,
  /// offline wallet, preloaded notifications, local updates, auto-sync, safety).
  final OfflineHub offline = OfflineHub();

  /// Off in tests: no timers simulating other people.
  final bool simulate;
  final Live? live;
  bool get isLive => live != null;

  World _world;
  World get world => _world;
  late SocialGraph graph;
  late SocialEngine engine;
  late Student me;
  late Progress progress;
  late Set<String> _initialFriends;
  bool onboarded = false;

  /// Live mode: signed in and data loaded.
  bool ready = false;
  String? myHandle;
  String? error;

  final Set<String> registered = {};
  final Set<String> viewedEvents = {};
  final Set<String> viewedPeopleFor = {};

  /// Anonymous interest signals: ids I've waved at. Identity is revealed
  /// only when the wave is returned.
  final Set<String> waved = {};
  final Set<String> wavesBack = {};

  /// People who waved at me per event, without saying who.
  final Map<String, int> incoming = {};

  Squad? squad;
  QuestRun? quest;
  final Map<String, ExchangeState> exchanges = {};

  /// People who asked to stay connected with me and I haven't answered.
  final Set<String> connectRequests = {};
  final Map<String, String> _handles = {};
  final List<Memory> memories = [];

  /// Live extras: Swipe Nights history, Pixel Venue bookmarks and avatar,
  /// and every Time Capsule memory I can see (rows from the server).
  final Map<String, String> swipeLog = {};
  final Set<String> venueBookmarks = {'fairy_arch'};
  Map<String, dynamic>? avatarJson;
  final List<Map<String, dynamic>> capsuleRows = [];
  final Set<String> unlockedEvents = {};
  final Set<String> newEdgeKeys = {};
  final List<Celebration> _celebrations = [];
  final List<CopilotTurn> copilotChat = [];
  bool copilotThinking = false;
  final Map<String, List<Icebreaker>> _icebreakers = {};
  final Set<String> _icebreakersLoading = {};
  bool icebreakersFromClaude = false;
  String? recruitedId;
  bool stamped = false;
  final List<Timer> _timers = [];
  Timer? _poll;
  bool _disposed = false;

  void _build() {
    graph = _world.buildGraph();
    final mine = _world.students.where((s) => s.id == (isLive ? live!.uid : Seed.meId));
    me = mine.isNotEmpty
        ? mine.first
        : Student(
            id: live?.uid ?? Seed.meId,
            name: '',
            course: '',
            year: 1,
            interests: const {},
            energy: SocialEnergy.meetNew,
            availability: Seed.me.availability,
          );
    progress = Progress();
    _initialFriends = graph.friendsOf(me.id);
    engine = SocialEngine(
      graph: graph,
      students: {for (final s in _world.students) s.id: s},
      events: {for (final e in _world.events) e.id: e},
      interests: {for (final i in _world.interests) i.id: i},
      attendance: [..._world.attendance],
    );
    if (graph.node(me.id) == null) graph.addNode(GraphNode(me.id, NodeKind.student, me.firstName));
    engine.students[me.id] = me;
    offline.cacheEvents(engine.events.values);
  }

  @override
  void dispose() {
    _disposed = true;
    offline.removeListener(notifyListeners);
    offline.dispose();
    for (final t in _timers) {
      t.cancel();
    }
    _poll?.cancel();
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  void _later(Duration d, VoidCallback f) {
    if (!simulate) {
      f();
      notifyListeners();
      return;
    }
    _timers.add(Timer(d, () {
      f();
      notifyListeners();
    }));
  }

  /// Runs a live call; transient mobile network drops switch to offline-safe
  /// mode cleanly instead of flashing raw socket/URI errors.
  Future<T?> _try<T>(Future<T> Function() f) async {
    try {
      final r = await f();
      if (error != null) {
        error = null;
        notifyListeners();
      }
      return r;
    } catch (e) {
      final raw = '$e';
      final isTransientNet = raw.contains('connection abort') ||
          raw.contains('SocketException') ||
          raw.contains('ClientException') ||
          raw.contains('Connection closed') ||
          raw.contains('Failed host lookup');
      if (isTransientNet) {
        // Silently keep cached data active; next poll will resync automatically.
        return null;
      }
      error = raw.replaceFirst('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  // ------------------------------------------------------------ lookups

  Student student(String id) => id == me.id ? me : engine.students[id]!;
  Student? maybeStudent(String id) => id == me.id ? me : engine.students[id];
  /// Anyone, including someone who joined after the last refresh.
  Student who(String id) =>
      maybeStudent(id) ??
      Student(id: id, name: 'Someone', course: '', year: 1, interests: const {}, energy: SocialEnergy.meetNew, availability: const {});
  Event event(String id) => engine.events[id]!;
  String interestLabel(String id) => engine.interests[id]?.label ?? id;
  List<Interest> get allInterests => _world.interests;
  Quest? questFor(String eventId) => _world.questFor(eventId);

  /// The event the organiser dashboard opens on: my squad's, else the one
  /// with the most registrations.
  String get focusEventId {
    if (squad != null) return squad!.event.id;
    final counts = <String, int>{};
    for (final a in engine.attendance) {
      counts[a.eventId] = (counts[a.eventId] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.isEmpty ? engine.events.keys.first : sorted.first.key;
  }

  /// Events open to discovery: everything except locked follow-ups.
  List<EventPick> get picks => engine.recommendEvents(me,
      candidates: engine.events.values.where((e) => !_world.lockedEvents.contains(e.id) || unlockedEvents.contains(e.id)));

  Celebration? takeCelebration() => _celebrations.isEmpty ? null : _celebrations.removeAt(0);
  bool get hasCelebration => _celebrations.isNotEmpty;

  StoryBeat get beat {
    if (stamped || exchanges.values.any((e) => e == ExchangeState.mutual)) return StoryBeat.afterstory;
    if (quest?.finished ?? false) return StoryBeat.afterstory;
    if (squad != null) return StoryBeat.adventure;
    if (viewedPeopleFor.isNotEmpty) return StoryBeat.squad;
    if (viewedEvents.isNotEmpty) return StoryBeat.connection;
    if (onboarded) return StoryBeat.discovery;
    return StoryBeat.problem;
  }

  /// Beats fully done, for the story strip.
  int get beatsDone {
    var n = 0;
    if (onboarded) n = 1;
    if (viewedEvents.isNotEmpty || squad != null) n = 2;
    if (viewedPeopleFor.isNotEmpty || squad != null) n = 3;
    if (squad != null) n = 4;
    if (quest?.finished ?? false) n = 5;
    if (stamped) n = 6;
    return n;
  }

  // ------------------------------------------------------------ live boot

  /// After sign-in: load the world, my profile and anything I was already
  /// part of, then start listening.
  Future<void> boot() async {
    final l = live;
    if (l == null) return;
    ready = false;
    notifyListeners();
    await _try(() async {
      await l.unsubscribeAll();
      offline.detach();
      _resetLocal();
      _world = await l.loadWorld();
      _build();
      onboarded = _world.students.any((s) => s.id == l.uid);
      if (onboarded) {
        myHandle = await l.myHandle();
        await _restore();
        _subscribeMine();
        await _restoreExtras();
      }
    });
    ready = true;
    notifyListeners();
  }

  Future<void> _restoreExtras() async {
    final l = live!;
    unawaited(offline.attach(l, focusEventId));
    await _try(() async {
      swipeLog
        ..clear()
        ..addAll(await l.swipes());
    });
    await _try(() async {
      final b = await l.bookmarks();
      if (b.isNotEmpty) {
        venueBookmarks
          ..clear()
          ..addAll(b);
      }
    });
    await _try(() async => avatarJson = await l.avatar());
    await refreshCapsule();
  }

  Future<void> refreshCapsule() async {
    final l = live;
    if (l == null) return;
    final rows = await _try(() => l.capsule());
    if (rows == null) return;
    capsuleRows
      ..clear()
      ..addAll(rows);
    notifyListeners();
  }

  String capsulePhotoUrl(String path) => live!.photoUrl(path);

  /// Swipe Nights: remembered on the server; a right swipe registers me.
  void recordSwipe(String eventId, String dir) {
    swipeLog[eventId] = dir;
    if (dir == 'right') registerSolo(eventId);
    if (isLive) _try(() => live!.swipe(eventId, dir));
    notifyListeners();
  }

  void toggleBookmark(String stallId) {
    final on = !venueBookmarks.contains(stallId);
    on ? venueBookmarks.add(stallId) : venueBookmarks.remove(stallId);
    if (isLive) _try(() => live!.setBookmark(stallId, on));
    notifyListeners();
  }

  void saveAvatar(Map<String, dynamic> a) {
    avatarJson = a;
    if (isLive) _try(() => live!.saveAvatar(a));
    notifyListeners();
  }

  /// Time Capsule: uploads the photo and saves the memory for my squad (or
  /// just me) at the current event. Returns false if the save failed.
  Future<bool> addCapsuleMemory(String text, Uint8List? photo) async {
    final l = live;
    if (l == null) return true;
    final r = await _try(() async {
      final path = photo == null ? null : await l.uploadPhoto(photo);
      return l.addCapsuleMemory(
          squadId: squad?.id, eventId: squad?.event.id ?? focusEventId, text: text, photoPath: path);
    });
    if (r == null) return false;
    await refreshCapsule();
    return true;
  }

  Future<void> _restore() async {
    final l = live!;
    registered.addAll(engine.attendance.where((a) => a.studentId == me.id).map((a) => a.eventId));
    for (final r in await l.xpLog()) {
      final src = XpSource.values.where((s) => s.name == r['source']);
      if (src.isNotEmpty) {
        progress.log.add(XpEntry(src.first, r['detail'] as String? ?? '',
            xp: r['xp'] as int, at: DateTime.parse(r['created_at'] as String).toLocal()));
      }
    }
    progress.unlocked.addAll(await l.achievements());
    for (final r in await l.stamps()) {
      final ev = engine.events[r['event_id']];
      if (ev == null) continue;
      progress.stamps.add(PassportStamp(
        eventId: ev.id,
        eventTitle: ev.title,
        date: ev.startsAt,
        squadName: r['squad_name'] as String?,
        peopleMet: List<String>.from(r['people_met'] as List? ?? const []),
        collectible: r['collectible'] as String?,
        memories: List.filled((r['memories'] as int?) ?? 0, ''),
      ));
      stamped = true;
    }
    for (final ev in registered) {
      final (sent, back) = await l.waves(ev);
      waved.addAll(sent);
      wavesBack.addAll(back);
    }
    for (final r in await l.exchanges()) {
      _applyExchange(r, quiet: true);
    }
    // The most recent squad I'm in, if any.
    for (final ev in registered) {
      final s = await l.mySquadFor(ev);
      if (s != null) {
        await _attachSquad(s, quiet: true);
        break;
      }
    }
    for (final e in _world.events) {
      if (_world.lockedEvents.contains(e.id) && _world.events.any((x) => x.followUpId == e.id && (quest?.finished ?? false))) {
        unlockedEvents.add(e.id);
      }
    }
  }

  void _subscribeMine() {
    final l = live!;
    // Waves returned to me (visible only because I waved first).
    l.listen('waves-me', table: 'waves', event: PostgresChangeEvent.insert, filter: Live.eq('to_id', me.id), onChange: (p) {
      final from = p.newRecord['from_id'] as String;
      if (wavesBack.add(from)) {
        final s = maybeStudent(from);
        if (s != null && waved.contains(from)) {
          _celebrations.add(Celebration('IT\'S MUTUAL!', s.name, 'You both waved. Say hi!'));
        }
        notifyListeners();
      }
    });
    // Someone added me to a squad.
    l.listen('members-me', table: 'squad_members', event: PostgresChangeEvent.insert, filter: Live.eq('user_id', me.id),
        onChange: (p) async {
      if (squad != null) return;
      final row = await l.squadById(p.newRecord['squad_id'] as String);
      if (row != null) {
        await _refreshWorld();
        await _attachSquad(row);
      }
    });
    // Exchanges in both directions.
    l.listen('ex-to-me', table: 'exchanges', event: PostgresChangeEvent.insert, filter: Live.eq('to_id', me.id),
        onChange: (p) => _applyExchange(p.newRecord));
    // New people and registrations change who matches: refresh quietly.
    l.listen('profiles', table: 'attendance', onChange: (_) => _refreshWorld());
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) {
      refreshIncoming();
      _syncActiveSquad();
    });
    refreshIncoming();
  }

  /// Reliable 4s background sync for active squad chat, members & arrivals
  /// (backs up WebSockets on flaky mobile 4G/Wi-Fi).
  Future<void> _syncActiveSquad() async {
    final l = live;
    final s = squad;
    if (l == null || s == null) return;
    final msgs = await _try(() => l.messages(s.id));
    final mems = await _try(() => l.members(s.id));
    if (msgs == null && mems == null) return;
    var changed = false;
    if (msgs != null) {
      final existingIds = {for (final c in s.chat) if (c.id != null) c.id};
      for (final m in msgs) {
        final id = (m['id'] as num?)?.toInt();
        if (id != null && existingIds.contains(id)) continue;
        final text = m['text'] as String? ?? '';
        if (id == null && s.chat.any((c) => c.text == text)) continue;
        s.chat.add(ChatLine(
          (m['sender_id'] as String?) ?? 'copilot',
          text,
          copilot: m['kind'] == 'copilot',
          id: id,
        ));
        changed = true;
      }
    }
    if (mems != null) {
      for (final m in mems) {
        final uid = m['user_id'] as String;
        if (m['arrived_at'] != null && s.arrived.add(uid)) changed = true;
        if (m['sharing_location'] == true && s.sharingLocation.add(uid)) changed = true;
        if (!s.members.any((x) => x.id == uid)) {
          s.members.add(who(uid));
          changed = true;
        }
      }
    }
    if (changed) notifyListeners();
  }

  bool _refreshing = false;

  /// Reloads people, events and registrations, keeping my session state.
  Future<void> _refreshWorld() async {
    final l = live;
    if (l == null || _refreshing) return;
    _refreshing = true;
    final w = await _try(l.loadWorld);
    _refreshing = false;
    if (w == null) return;
    _world = w;
    final keepEdges = graph.edges.where((e) => newEdgeKeys.contains(edgeKey(e.a, e.b, e.kind))).toList();
    _build();
    for (final e in keepEdges) {
      graph.link(e.a, e.b, e.kind);
    }
    notifyListeners();
  }

  Future<void> refreshIncoming() async {
    final l = live;
    if (l == null) return;
    for (final ev in {...registered, ...viewedPeopleFor}) {
      final n = await _try(() => l.incomingWaves(ev));
      if (n != null && incoming[ev] != n) {
        incoming[ev] = n;
        notifyListeners();
      }
    }
  }

  Future<void> signOut() async {
    _poll?.cancel();
    await live?.signOut();
    _resetLocal();
    ready = false;
    notifyListeners();
  }

  // ------------------------------------------------------------ actions

  Future<void> completeOnboarding({
    required String name,
    required Set<String> interests,
    required SocialEnergy energy,
    String course = '',
    int year = 1,
    String handle = '',
    Set<String> knows = const {},
  }) async {
    final base = isLive ? me : Seed.me;
    me = Student(
      id: me.id,
      name: name.trim().isEmpty ? (base.name.isEmpty ? 'Student' : base.name) : name.trim(),
      course: course.trim().isEmpty ? base.course : course.trim(),
      year: isLive ? year : base.year,
      interests: interests,
      energy: energy,
      availability: base.availability,
      zone: base.zone,
      budget: base.budget,
      reputation: base.reputation,
    );
    engine.students[me.id] = me;
    graph.addNode(GraphNode(me.id, NodeKind.student, me.firstName));
    for (final i in interests) {
      graph.link(me.id, i, EdgeKind.likes);
    }
    for (final k in knows) {
      _edge(me.id, k, EdgeKind.connected);
    }
    if (isLive) {
      final h = handle.trim().isEmpty ? '@${me.firstName.toLowerCase()}' : handle.trim();
      final ok = await _try(() async {
        await live!.saveProfile(me, handle: h);
        for (final k in knows) {
          await live!.addTie(k, EdgeKind.connected);
        }
        return true;
      });
      if (ok != true) return;
      myHandle = h;
      _initialFriends = graph.friendsOf(me.id);
      onboarded = true;
      _subscribeMine();
    } else {
      onboarded = true;
    }
    notifyListeners();
  }

  void viewEvent(String id) {
    if (viewedEvents.add(id)) notifyListeners();
  }

  void viewPeople(String eventId) {
    if (viewedPeopleFor.add(eventId)) {
      notifyListeners();
      refreshIncoming();
    }
  }

  void registerSolo(String eventId) {
    if (!registered.add(eventId)) return;
    engine.attendance.add(Attendance(me.id, eventId, solo: true, lookingForCompany: true));
    _edge(me.id, eventId, EdgeKind.attends);
    if (isLive) _try(() => live!.register(eventId));
    notifyListeners();
  }

  /// Anonymous wave. The other person sees "someone compatible is
  /// interested", never who, until they wave back.
  void wave(String id, {String? eventId}) {
    if (!waved.add(id)) return;
    notifyListeners();
    if (isLive) {
      final ev = eventId ?? viewedPeopleFor.lastOrNull ?? focusEventId;
      _try(() async {
        await live!.wave(id, ev);
        // A wave back that already happened (or a demo student's instant
        // reply) is only readable now that I've waved too.
        final (_, back) = await live!.waves(ev);
        if (back.contains(id) && wavesBack.add(id)) {
          final s = maybeStudent(id);
          if (s != null) _celebrations.add(Celebration('IT\'S MUTUAL!', s.name, 'You both waved. Say hi!'));
          notifyListeners();
        }
        refreshIncoming();
      });
      return;
    }
    // In the seeded world the strong fits wave back.
    if (const {'kabir', 'zoya', 'tara', 'arjun', 'ananya'}.contains(id)) {
      _later(const Duration(milliseconds: 1400), () => wavesBack.add(id));
    }
  }

  bool revealed(String id) => waved.contains(id) && wavesBack.contains(id);

  /// People I've mutually waved with at [eventId]: seated in my squad first.
  Set<String> mutualAt(String eventId) => {
        for (final id in waved)
          if (wavesBack.contains(id) && engine.attendance.any((a) => a.studentId == id && a.eventId == eventId)) id
      };

  SquadProposal proposeSquad(Event e, {Set<String> exclude = const {}}) =>
      engine.formSquad(me, e, exclude: exclude, keep: mutualAt(e.id));

  Future<void> joinSquad(SquadProposal p, Event e) async {
    registerSolo(e.id);
    if (isLive) {
      final l = live!;
      final row = await _try(() async =>
          await l.mySquadFor(e.id) ??
          await l.findOpenSquad(e.id) ??
          await l.createSquad(
            eventId: e.id,
            name: p.name,
            cohesion: p.cohesion,
            shared: p.sharedInterests,
            memberIds: p.members.map((m) => m.id).toList(),
            meetupPoint: _meetupPointFor(e),
          ));
      if (row == null) return;
      await _attachSquad(row);
      // Claude writes the welcome; it arrives over realtime.
      _try(() => l.copilot({'action': 'squad_intro', 'squad_id': row['id']})).then((r) {
        if (r == null) _localIntro();
      });
      return;
    }
    final s = Squad(
      id: 'local_${e.id}',
      name: p.name,
      event: e,
      members: p.members,
      cohesion: p.cohesion,
      sharedInterests: p.sharedInterests,
      meetupPoint: _meetupPointFor(e),
      meetupCode: _codeFor(p.name),
      meetupAt: e.startsAt.subtract(const Duration(minutes: 30)),
    );
    squad = s;
    // Two squadmates already opted in to sharing on their way over.
    s.sharingLocation.addAll(s.others(me.id).take(2).map((m) => m.id));
    _squadJoined(s);
    _localIntro();
    notifyListeners();

    final others = s.others(me.id);
    _later(const Duration(milliseconds: 1200),
        () => s.chat.add(ChatLine(others[0].id, 'Hey all! First time going to ${e.title}, so glad this exists 🙌')));
    if (others.length > 1) {
      _later(const Duration(milliseconds: 2600),
          () => s.chat.add(ChatLine(others[1].id, '${s.meetupPoint} works. I\'ll be the one with the film camera.')));
    }
    if (others.length > 2) {
      _later(const Duration(milliseconds: 4200), () => s.chat.add(ChatLine(others[2].id, 'Count me in! Food trucks first?')));
    }
  }

  String _meetupPointFor(Event e) => e.id == Seed.festivalId
      ? 'Lantern Gate'
      : (e.activities.isNotEmpty ? e.activities.first.area : '${e.venue} entrance');

  static String _codeFor(String seed) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random(seed.hashCode);
    return List.generate(6, (_) => alphabet[r.nextInt(alphabet.length)]).join();
  }

  /// Shared bookkeeping once I'm in a squad, local or live.
  void _squadJoined(Squad s, {bool quiet = false}) {
    final squadNode = 'squad_${s.id}';
    graph.addNode(GraphNode(squadNode, NodeKind.squad, s.name));
    for (final m in s.members) {
      _edge(m.id, squadNode, EdgeKind.memberOf);
    }
    final q = questFor(s.event.id);
    quest ??= q == null ? null : QuestRun(q);
    if (!quiet) {
      _award(XpSource.joinSquad, s.name);
      _unlock(Achievements.soloToSquad);
      _celebrations.add(Celebration('SQUAD UP!', s.name, '${s.members.length} people, ${s.percent}% in sync'));
    }
  }

  void _localIntro() {
    final s = squad;
    if (s == null) return;
    final others = s.others(me.id);
    if (others.isEmpty) return;
    final first = others.first;
    final ib = engine.icebreakers(me, first, event: s.event);
    s.chat.addAll([
      ChatLine(
          'copilot',
          'Welcome to ${s.name}! You were matched because you share '
              '${s.sharedInterests.isEmpty ? 'the same kind of night' : s.sharedInterests.take(2).join(' and ').toLowerCase()}, and everyone here came solo.',
          copilot: true),
      ChatLine('copilot', 'Starter for ${me.firstName}: ${ib.first.context} Ask ${first.firstName}: "${ib.first.ask}"',
          copilot: true),
    ]);
    notifyListeners();
  }

  /// Loads a live squad and listens to its chat, arrivals, quest and wall.
  Future<void> _attachSquad(Map<String, dynamic> row, {bool quiet = false}) async {
    final l = live!;
    final id = row['id'] as String;
    final ev = engine.events[row['event_id']];
    if (ev == null) return;
    final memberRows = await l.members(id);
    if (memberRows.any((m) => engine.students[m['user_id']] == null)) {
      await _refreshWorld();
    }
    final members = <Student>[
      for (final m in memberRows)
        if (maybeStudent(m['user_id'] as String) != null) student(m['user_id'] as String)
    ];
    final s = Squad(
      id: id,
      name: row['name'] as String,
      event: ev,
      members: members,
      cohesion: ((row['cohesion'] ?? 0) as num).toDouble(),
      sharedInterests: List<String>.from(row['shared'] as List? ?? const []),
      meetupPoint: row['meetup_point'] as String,
      meetupCode: row['meetup_code'] as String,
      meetupAt: ev.startsAt.subtract(const Duration(minutes: 30)),
    );
    for (final m in memberRows) {
      if (m['arrived_at'] != null) s.arrived.add(m['user_id'] as String);
      if (m['sharing_location'] == true) s.sharingLocation.add(m['user_id'] as String);
    }
    for (final m in await l.messages(id)) {
      s.chat.add(_line(m));
    }
    squad = s;
    registered.add(ev.id);
    _squadJoined(s, quiet: quiet);
    if (!quiet) unawaited(offline.attach(l, ev.id));
    for (final p in await l.progress(id)) {
      _applyStep(p['step_id'] as String, p['done_by'] as String? ?? '', quiet: true);
    }
    for (final m in await l.memories(id)) {
      memories.add(_memory(m));
    }
    if (quest?.finished ?? false) {
      final f = ev.followUpId;
      if (f != null) unlockedEvents.add(f);
    }
    notifyListeners();

    l.listen('msg', table: 'messages', event: PostgresChangeEvent.insert, filter: Live.eq('squad_id', id), onChange: (p) {
      final line = _line(p.newRecord);
      if (s.chat.any((c) => c.id != null && c.id == line.id)) return;
      s.chat.add(line);
      notifyListeners();
    });
    l.listen('members', table: 'squad_members', filter: Live.eq('squad_id', id), onChange: (p) async {
      final r = p.newRecord;
      final uid = r['user_id'] as String?;
      if (uid == null) return;
      if (maybeStudent(uid) == null) await _refreshWorld();
      if (!s.members.any((m) => m.id == uid) && maybeStudent(uid) != null) s.members.add(student(uid));
      if (r['arrived_at'] != null) s.arrived.add(uid);
      r['sharing_location'] == true ? s.sharingLocation.add(uid) : s.sharingLocation.remove(uid);
      _maybeGathered();
      notifyListeners();
    });
    l.listen('progress', table: 'quest_progress', event: PostgresChangeEvent.insert, filter: Live.eq('squad_id', id),
        onChange: (p) {
      _applyStep(p.newRecord['step_id'] as String, p.newRecord['done_by'] as String? ?? '');
      notifyListeners();
    });
    l.listen('memories', table: 'memories', event: PostgresChangeEvent.insert, filter: Live.eq('squad_id', id),
        onChange: (p) {
      final m = _memory(p.newRecord);
      if (memories.any((x) => x.id == m.id)) return;
      memories.add(m);
      notifyListeners();
    });
    _maybeGathered();
  }

  ChatLine _line(Map<String, dynamic> m) => ChatLine(
        (m['sender_id'] as String?) ?? 'copilot',
        m['text'] as String,
        copilot: m['kind'] == 'copilot',
        id: (m['id'] as num?)?.toInt(),
      );

  Memory _memory(Map<String, dynamic> m) {
    final path = m['photo_path'] as String?;
    return Memory(
      m['by_id'] as String? ?? '',
      m['text'] as String? ?? '',
      MemoryKind.values.firstWhere((k) => k.name == m['kind'], orElse: () => MemoryKind.note),
      photoUrl: path == null ? null : live!.photoUrl(path),
      id: (m['id'] as num?)?.toInt(),
    );
  }

  void sendChat(String text) {
    final s = squad;
    if (s == null || text.trim().isEmpty) return;
    if (isLive) {
      _try(() async {
        await live!.send(s.id, text.trim());
        // A demo squadmate answers in character; real people answer themselves.
        if (s.members.any((m) => m.id != me.id && _isDemo(m.id))) {
          await live!.copilot({'action': 'demo_reply', 'squad_id': s.id});
        }
      });
      return;
    }
    s.chat.add(ChatLine(me.id, text.trim()));
    notifyListeners();
  }

  bool _isDemo(String id) => !RegExp(r'^[0-9a-f]{8}-').hasMatch(id);

  void toggleLocationShare() {
    final s = squad;
    if (s == null) return;
    final on = !s.sharingLocation.contains(me.id);
    on ? s.sharingLocation.add(me.id) : s.sharingLocation.remove(me.id);
    if (isLive) _try(() => live!.setSharing(s.id, on));
    notifyListeners();
  }

  /// QR check-in at the meetup point. Returns whether the code matched.
  /// Offline, the rest of the squad arrives over the next few seconds.
  Future<bool> checkIn(String code) async {
    final s = squad;
    if (s == null) return false;
    if (s.arrived.contains(me.id)) return true;
    final clean = code.trim().toUpperCase();
    if (isLive) {
      final ok = await _try(() => live!.checkIn(s.id, clean));
      if (ok != true) return false;
    } else if (clean != s.meetupCode) {
      return false;
    }
    s.arrived.add(me.id);
    s.sharingLocation.add(me.id);
    _award(XpSource.attend, s.event.title);
    _unlock(Achievements.firstTimer);
    notifyListeners();
    if (isLive) {
      _maybeGathered();
      return true;
    }
    final others = s.others(me.id);
    for (var i = 0; i < others.length; i++) {
      final id = others[i].id;
      _later(Duration(milliseconds: 700 + 650 * i), () {
        s.arrived.add(id);
        s.sharingLocation.add(id);
        _maybeGathered();
      });
    }
    return true;
  }

  void _maybeGathered() {
    final s = squad;
    final q = quest;
    if (s == null || q == null || !allArrived || q.isDone('gather')) return;
    if (!q.quest.steps.any((x) => x.id == 'gather')) return;
    if (isLive) {
      _try(() => live!.completeStep(s.id, q.quest.id, 'gather'));
    } else {
      _applyStep('gather', me.id);
      s.chat.add(ChatLine('copilot', 'Everyone\'s at ${s.meetupPoint}. Your first quest stop is unlocked.', copilot: true));
    }
  }

  bool get allArrived => squad != null && squad!.members.every((m) => squad!.arrived.contains(m.id));

  /// People in the squad I had no tie to before today.
  List<Student> get newPeople {
    final s = squad;
    if (s == null) return [];
    return s.others(me.id).where((m) => !_initialFriends.contains(m.id)).toList();
  }

  void discoWith(String id) {
    _edge(me.id, id, EdgeKind.questedWith);
    _award(XpSource.meetNew, student(id).firstName);
    _step('disco');
    notifyListeners();
  }

  /// Returns whether the answer was right.
  bool answerQuiz(int choice) {
    final step = quest?.quest.steps.where((s) => s.id == 'quiz').firstOrNull;
    final ok = step != null && choice == step.answer;
    if (ok) _step('quiz');
    notifyListeners();
    return ok;
  }

  /// Squad portrait: a real camera photo when there is one.
  Future<void> snapMural({Uint8List? photo}) async {
    final s = squad!;
    final text = '${s.name} at the Mural Wall';
    await _addMemory(text, MemoryKind.photo, photo: photo);
    _step('mural');
    notifyListeners();
  }

  /// Solo attendees outside the squad, for the recruit step.
  List<Compatibility> get recruitable {
    final s = squad;
    if (s == null) return [];
    final ids = s.members.map((m) => m.id).toSet();
    return engine.findMyPeople(me, s.event, soloOnly: true).where((c) => !ids.contains(c.other.id)).toList();
  }

  void recruit(String id) {
    recruitedId = id;
    _edge(me.id, id, EdgeKind.questedWith);
    _award(XpSource.welcomeSolo, student(id).firstName);
    _step('recruit');
    notifyListeners();
  }

  /// I complete a step: live it goes to the server and comes back to every
  /// squad member over realtime.
  void _step(String stepId) {
    final s = squad;
    final q = quest;
    if (s == null || q == null || q.isDone(stepId)) return;
    if (isLive) {
      _try(() => live!.completeStep(s.id, q.quest.id, stepId));
    } else {
      _applyStep(stepId, me.id);
    }
  }

  void _applyStep(String stepId, String by, {bool quiet = false}) {
    final q = quest;
    if (q == null || q.isDone(stepId)) return;
    final step = q.quest.steps.where((s) => s.id == stepId).firstOrNull;
    if (step == null) return;
    if (!quiet) _award(XpSource.questStep, step.title);
    if (q.complete(stepId, by)) _finishQuest(quiet: quiet);
  }

  void _finishQuest({bool quiet = false}) {
    final s = squad!;
    final q = quest!.quest;
    final follow = s.event.followUpId;
    if (follow != null) unlockedEvents.add(follow);
    if (quiet) return;
    _award(XpSource.questComplete, q.title);
    _unlock(Achievements.questCrew);
    // Shared reward: the whole squad gets quested-with ties.
    for (var i = 0; i < s.members.length; i++) {
      for (var j = i + 1; j < s.members.length; j++) {
        _edge(s.members[i].id, s.members[j].id, EdgeKind.questedWith);
      }
    }
    _celebrations.add(Celebration('QUEST COMPLETE!', q.title, '+${q.xp} XP for everyone · ${q.collectible}'));
    if (!isLive) {
      s.chat.add(ChatLine('copilot',
          'Quest complete! ${s.name} unlocked ${follow == null ? 'a new storyline' : event(follow).title}. Want me to hold five spots?',
          copilot: true));
    }
  }

  // --------------------------------------------------------- afterstory

  /// I opt in to staying connected. They opt in (or not) on their side;
  /// details reveal only when both have.
  void askToConnect(String id) {
    final cur = exchanges[id] ?? ExchangeState.none;
    if (cur != ExchangeState.none) return;
    exchanges[id] = ExchangeState.asked;
    final wasRequested = connectRequests.remove(id);
    notifyListeners();
    if (isLive) {
      _try(() async {
        await live!.askToConnect(id, squad?.event.id ?? focusEventId);
        if (wasRequested) _becomeMutual(id);
        // Demo students answer instantly server-side.
        for (final r in await live!.exchanges()) {
          _applyExchange(r);
        }
      });
      return;
    }
    // Arjun prefers to keep it at the squad for now: consent goes both ways.
    final accepts = id != 'arjun';
    _later(Duration(milliseconds: 900 + (id.hashCode % 5) * 250), () {
      accepts ? _becomeMutual(id) : exchanges[id] = ExchangeState.declined;
    });
  }

  void _applyExchange(Map<String, dynamic> r, {bool quiet = false}) {
    final from = r['from_id'] as String, to = r['to_id'] as String;
    final declined = r['declined'] == true;
    if (from == me.id) {
      exchanges.putIfAbsent(to, () => ExchangeState.asked);
      return;
    }
    if (to != me.id) return;
    final mine = exchanges[from];
    if (declined) {
      if (mine == ExchangeState.asked) exchanges[from] = ExchangeState.declined;
    } else if (mine == ExchangeState.asked) {
      _becomeMutual(from, quiet: quiet);
    } else if (mine == null) {
      connectRequests.add(from);
    }
    notifyListeners();
  }

  void _becomeMutual(String id, {bool quiet = false}) {
    if (exchanges[id] == ExchangeState.mutual) return;
    exchanges[id] = ExchangeState.mutual;
    _edge(me.id, id, EdgeKind.connected);
    if (isLive) {
      live!.handleOf(id).then((h) {
        if (h != null) {
          _handles[id] = h;
          notifyListeners();
        }
      });
    }
    if (quiet) return;
    _award(XpSource.connect, maybeStudent(id)?.firstName ?? 'someone');
    final n = exchanges.values.where((e) => e == ExchangeState.mutual).length;
    if (n >= 3) _unlock(Achievements.socialButterfly);
    notifyListeners();
  }

  String handleFor(String id) {
    if (_handles[id] != null) return _handles[id]!;
    if (isLive) return '…';
    final s = student(id);
    return '@${s.firstName.toLowerCase()}.${s.name.split(' ').last.toLowerCase().substring(0, 3)}';
  }

  Future<void> addMemory(String text, MemoryKind kind, {Uint8List? photo}) async {
    if (text.trim().isEmpty && photo == null) return;
    await _addMemory(text.trim(), photo != null ? MemoryKind.photo : kind, photo: photo);
    notifyListeners();
  }

  Future<void> _addMemory(String text, MemoryKind kind, {Uint8List? photo}) async {
    final s = squad;
    if (isLive && s != null) {
      await _try(() async {
        final path = photo == null ? null : await live!.uploadPhoto(photo);
        await live!.addMemory(s.id, text, kind.name, photoPath: path);
      });
    } else {
      memories.add(Memory(me.id, text, kind, bytes: photo));
    }
    _award(XpSource.memory, kind == MemoryKind.photo ? 'Photo on the memory wall' : 'Memory wall');
  }

  void stampPassport() {
    if (stamped) return;
    final s = squad;
    if (s == null) return;
    stamped = true;
    final stamp = PassportStamp(
      eventId: s.event.id,
      eventTitle: s.event.title,
      date: s.event.startsAt,
      squadName: s.name,
      peopleMet: [
        ...s.others(me.id).map((m) => m.firstName),
        if (recruitedId != null) student(recruitedId!).firstName,
      ],
      collectible: (quest?.finished ?? false) ? quest!.quest.collectible : null,
      memories: memories.map((m) => m.text).toList(),
    );
    progress.stamps.add(stamp);
    if (isLive) _try(() => live!.stamp(stamp));
    _award(XpSource.leadSquad, 'Kept ${s.name} together');
    _celebrations.add(Celebration('STAMPED!', s.event.title, 'Added to your passport'));
    notifyListeners();
  }

  // ------------------------------------------------------------ copilot

  /// Icebreakers for [other]: Claude in live mode, the engine's templates
  /// offline or if the call fails. Cached per person.
  List<Icebreaker> icebreakersFor(Student other) {
    final cached = _icebreakers[other.id];
    if (cached != null) return cached;
    final local = engine.icebreakers(me, other, event: squad?.event);
    if (isLive && _icebreakersLoading.add(other.id)) {
      final reasons = engine.compatibility(me, other, event: squad?.event).reasons.map((r) => r.text).toList();
      _try(() => live!.copilot({
            'action': 'icebreakers',
            'other_id': other.id,
            'event_id': squad?.event.id,
            'reasons': reasons,
          })).then((r) {
        final list = (r?['icebreakers'] as List?) ?? const [];
        if (list.isNotEmpty) {
          _icebreakers[other.id] = [
            for (final i in list) Icebreaker((i as Map)['context'] as String, i['ask'] as String)
          ];
          icebreakersFromClaude = true;
          notifyListeners();
        }
      });
    }
    return local;
  }

  Future<void> askCopilot(String question) async {
    final q = question.trim();
    if (q.isEmpty || copilotThinking) return;
    copilotChat.add(CopilotTurn(true, q));
    copilotThinking = true;
    notifyListeners();
    String? answer;
    if (isLive) {
      final history = [
        for (final t in copilotChat.take(copilotChat.length - 1)) {'role': t.fromMe ? 'student' : 'copilot', 'text': t.text}
      ];
      final r = await _try(() => live!.copilot({
            'action': 'ask',
            'question': q,
            'squad_id': squad?.id,
            'event_id': squad?.event.id ?? viewedEvents.lastOrNull,
            'history': history,
          }));
      answer = r?['answer'] as String?;
      if (answer != null) error = null;
    } else {
      if (simulate) await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    copilotChat.add(CopilotTurn(false, answer ?? _offlineAnswer(q), offline: answer == null));
    copilotThinking = false;
    notifyListeners();
  }

  /// Rule-based fallback so the copilot still helps without a connection.
  String _offlineAnswer(String q) {
    final s = squad;
    final text = q.toLowerCase();
    final e = s?.event ?? (viewedEvents.isEmpty ? null : event(viewedEvents.last));
    final next = quest?.quest.steps.where((x) => !quest!.isDone(x.id)).firstOrNull;
    if (s != null && (text.contains('where') || text.contains('meet') || text.contains('lost'))) {
      return 'Head to ${s.meetupPoint}. ${s.arrived.length} of ${s.members.length} are there, and your check-in code is ${s.meetupCode}.';
    }
    if (text.contains('alone') || text.contains('nobody') || text.contains('no one') || text.contains('bored')) {
      final pick = s != null ? newPeople.firstOrNull : null;
      if (pick != null) {
        final ib = engine.icebreakers(me, pick, event: e).first;
        return 'Message ${pick.firstName} in the squad chat and meet at ${next?.area ?? s!.meetupPoint}. Opener: "${ib.ask}"';
      }
      final c = e == null ? null : engine.findMyPeople(me, e, soloOnly: true).firstOrNull;
      if (c != null) {
        return '${c.other.firstName} is also here solo and you\'re a ${(c.score * 100).round()}% fit. Wave from the people list; if it\'s mutual, you\'ll both see names.';
      }
    }
    if (next != null) {
      return 'Next up is "${next.title}" at ${next.area ?? 'the venue'}: ${next.hint}';
    }
    if (e != null && e.activities.isNotEmpty) {
      return 'Try ${e.activities.first.name} at ${e.activities.first.area}. It\'s the easiest place to start a conversation.';
    }
    return 'Pick an event on Discover and tap "Find my people". I\'ll take it from there.';
  }

  // ------------------------------------------------------------ organiser

  /// Organiser Intelligence for one event. Live it's a server aggregate over
  /// everyone; offline it's computed from this device's demo state.
  Future<OrganiserStats> organiserStats(String eventId) async {
    if (isLive) {
      final j = await _try(() => live!.organiserStats(eventId));
      if (j != null) return OrganiserStats.fromJson(j);
    }
    final att = engine.attendance.where((a) => a.eventId == eventId).toList();
    final s = squad?.event.id == eventId ? squad : null;
    final soloIds = att.where((a) => a.solo).map((a) => a.studentId).toSet();
    final q = s == null ? null : quest;
    return OrganiserStats(
      registered: att.length,
      solo: soloIds.length,
      checkedIn: s?.arrived.length ?? 0,
      squads: s == null ? 0 : 1,
      inSquads: s?.members.length ?? 0,
      soloInSquads: s?.members.where((m) => soloIds.contains(m.id)).length ?? 0,
      arrived: s?.arrived.length ?? 0,
      questsStarted: (q?.completedBy.isNotEmpty ?? false) ? 1 : 0,
      questsFinished: (q?.finished ?? false) ? 1 : 0,
      mutualWaves: waved.where(wavesBack.contains).length,
      connections: exchanges.values.where((e) => e == ExchangeState.mutual).length,
      memories: s == null ? 0 : memories.length,
      messages: s?.chat.where((c) => !c.copilot).length ?? 0,
      stepCounts: {for (final e in (q?.completedBy.keys ?? const <String>[])) e: 1},
    );
  }

  /// Squads at an event with their meetup codes, for printing QRs.
  Future<List<({String id, String name, String point, String code, int size})>> squadsAt(String eventId) async {
    if (isLive) {
      final rows = await _try(() => live!.squadsAt(eventId)) ?? const [];
      return [
        for (final r in rows)
          (
            id: r['id'] as String,
            name: r['name'] as String,
            point: r['meetup_point'] as String,
            code: r['meetup_code'] as String,
            size: ((r['squad_members'] as List?)?.firstOrNull as Map?)?['count'] as int? ?? 0,
          )
      ];
    }
    final s = squad;
    return [
      if (s != null && s.event.id == eventId)
        (id: s.id, name: s.name, point: s.meetupPoint, code: s.meetupCode, size: s.members.length)
    ];
  }

  // ------------------------------------------------------------ reset

  void _resetLocal() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    registered.clear();
    viewedEvents.clear();
    viewedPeopleFor.clear();
    waved.clear();
    wavesBack.clear();
    incoming.clear();
    squad = null;
    quest = null;
    exchanges.clear();
    connectRequests.clear();
    _handles.clear();
    memories.clear();
    unlockedEvents.clear();
    newEdgeKeys.clear();
    _celebrations.clear();
    copilotChat.clear();
    _icebreakers.clear();
    _icebreakersLoading.clear();
    recruitedId = null;
    stamped = false;
    onboarded = false;
    error = null;
  }

  /// Offline: replay the demo from the start. Live: reload from the server.
  void reset() {
    if (isLive) {
      boot();
      return;
    }
    _resetLocal();
    _world = Seed.world;
    _build();
    notifyListeners();
  }

  // ------------------------------------------------------------ helpers

  void _edge(String a, String b, EdgeKind k) {
    if (graph.node(a) == null || graph.node(b) == null) return;
    final isNew = graph.edgeBetween(a, b, k) == null;
    graph.link(a, b, k);
    if (isNew) {
      newEdgeKeys.add(edgeKey(a, b, k));
      if (isLive && a == me.id && (k == EdgeKind.questedWith || k == EdgeKind.connected)) {
        _try(() => live!.addTie(b, k));
      }
    }
  }

  static String edgeKey(String a, String b, EdgeKind k) {
    final x = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
    return '$x|${k.name}';
  }

  void _award(XpSource s, String detail) {
    final e = progress.award(s, detail);
    if (isLive) _try(() => live!.logXp(s.name, e.xp, detail));
  }

  void _unlock(Achievement a) {
    if (progress.unlock(a) && isLive) _try(() => live!.unlock(a.id));
  }
}

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  static AppStore read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<StoreScope>()!.widget as StoreScope).notifier!;
}
