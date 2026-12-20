import 'dart:async';

import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:flutter/widgets.dart';

/// Where a post-event connection stands. Contact details are only shown at
/// [mutual]: nothing is shared automatically.
enum ExchangeState { none, asked, mutual, declined }

class ChatLine {
  final String fromId;
  final String text;
  final bool copilot;
  ChatLine(this.fromId, this.text, {this.copilot = false});
}

class Memory {
  final String byId;
  final String text;
  final MemoryKind kind;
  Memory(this.byId, this.text, this.kind);
}

enum MemoryKind { note, photo, highlight }

class Squad {
  final String name;
  final Event event;
  final List<Student> members;
  final double cohesion;
  final List<String> sharedInterests;
  final String meetupPoint;
  final DateTime meetupAt;
  final Set<String> arrived = {};

  /// Members sharing a temporary location. Opt-in, per person.
  final Set<String> sharingLocation = {};
  final List<ChatLine> chat = [];
  Squad({
    required this.name,
    required this.event,
    required this.members,
    required this.cohesion,
    required this.sharedInterests,
    required this.meetupPoint,
    required this.meetupAt,
  });

  List<Student> others(String meId) => members.where((m) => m.id != meId).toList();
}

/// A burst-worthy moment the UI should celebrate once.
class Celebration {
  final String word;
  final String title;
  final String detail;
  Celebration(this.word, this.title, this.detail);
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

class AppStore extends ChangeNotifier {
  AppStore({this.simulate = true}) {
    _build();
  }

  /// Off in tests: no timers simulating other people.
  final bool simulate;

  late SocialGraph graph;
  late SocialEngine engine;
  late Student me;
  late Progress progress;
  late Set<String> _initialFriends;
  bool onboarded = false;

  final Set<String> registered = {};
  final Set<String> viewedEvents = {};
  final Set<String> viewedPeopleFor = {};

  /// Anonymous interest signals: ids I've waved at. Identity is revealed
  /// only when the wave is returned.
  final Set<String> waved = {};
  final Set<String> wavesBack = {};

  Squad? squad;
  QuestRun? quest;
  final Map<String, ExchangeState> exchanges = {};
  final List<Memory> memories = [];
  final Set<String> unlockedEvents = {};
  final Set<String> newEdgeKeys = {};
  final List<Celebration> _celebrations = [];
  String? recruitedId;
  bool stamped = false;
  final List<Timer> _timers = [];

  void _build() {
    graph = Seed.buildGraph();
    me = Seed.me;
    progress = Progress();
    _initialFriends = graph.friendsOf(Seed.meId);
    engine = SocialEngine(
      graph: graph,
      students: {for (final s in [Seed.me, ...Seed.students]) s.id: s},
      events: {for (final e in Seed.events) e.id: e},
      interests: {for (final i in Seed.interests) i.id: i},
      attendance: [...Seed.attendance],
    );
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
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

  // ------------------------------------------------------------ lookups

  Student student(String id) => id == me.id ? me : engine.students[id]!;
  Event event(String id) => engine.events[id]!;
  String interestLabel(String id) => engine.interests[id]?.label ?? id;
  List<Interest> get allInterests => Seed.interests;

  /// Events open to discovery: everything except locked follow-ups.
  List<EventPick> get picks => engine.recommendEvents(me,
      candidates: engine.events.values.where((e) => e.id != Seed.followUpId || unlockedEvents.contains(e.id)));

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
    if (viewedEvents.isNotEmpty) n = 2;
    if (viewedPeopleFor.isNotEmpty) n = 3;
    if (squad != null) n = 4;
    if (quest?.finished ?? false) n = 5;
    if (stamped) n = 6;
    return n;
  }

  // ------------------------------------------------------------ actions

  void completeOnboarding({required String name, required Set<String> interests, required SocialEnergy energy}) {
    me = Student(
      id: Seed.meId,
      name: name.trim().isEmpty ? Seed.me.name : name.trim(),
      course: Seed.me.course,
      year: Seed.me.year,
      interests: interests,
      energy: energy,
      availability: Seed.me.availability,
      zone: Seed.me.zone,
      budget: Seed.me.budget,
    );
    engine.students[me.id] = me;
    // Keep the graph's interest edges in step with the profile.
    for (final i in interests) {
      graph.link(me.id, i, EdgeKind.likes);
    }
    onboarded = true;
    notifyListeners();
  }

  void viewEvent(String id) {
    if (viewedEvents.add(id)) notifyListeners();
  }

  void viewPeople(String eventId) {
    if (viewedPeopleFor.add(eventId)) notifyListeners();
  }

  void registerSolo(String eventId) {
    if (!registered.add(eventId)) return;
    engine.attendance.add(Attendance(me.id, eventId, solo: true, lookingForCompany: true));
    _edge(me.id, eventId, EdgeKind.attends);
    notifyListeners();
  }

  /// Anonymous wave. The other person sees "someone compatible is
  /// interested", never who, until they wave back.
  void wave(String id) {
    if (!waved.add(id)) return;
    notifyListeners();
    // In the seeded world the strong fits wave back.
    if (const {'kabir', 'zoya', 'tara', 'arjun', 'ananya'}.contains(id)) {
      _later(const Duration(milliseconds: 1400), () => wavesBack.add(id));
    }
  }

  bool revealed(String id) => waved.contains(id) && wavesBack.contains(id);

  void joinSquad(SquadProposal p, Event e) {
    final s = Squad(
      name: p.name,
      event: e,
      members: p.members,
      cohesion: p.cohesion,
      sharedInterests: p.sharedInterests,
      meetupPoint: 'Lantern Gate',
      meetupAt: e.startsAt.subtract(const Duration(minutes: 30)),
    );
    squad = s;
    // Two squadmates already opted in to sharing on their way over.
    s.sharingLocation.addAll(s.others(me.id).take(2).map((m) => m.id));
    registerSolo(e.id);
    final squadId = 'squad_${e.id}';
    graph.addNode(GraphNode(squadId, NodeKind.squad, p.name));
    for (final m in p.members) {
      _edge(m.id, squadId, EdgeKind.memberOf);
    }
    final others = s.others(me.id);
    final first = others.first;
    final ib = engine.icebreakers(me, first, event: e);
    s.chat.addAll([
      ChatLine('copilot',
          'Welcome to ${p.name}! You were matched because you share ${p.sharedInterests.take(2).join(' and ').toLowerCase()}, and everyone here came solo.',
          copilot: true),
      ChatLine('copilot', 'Starter for ${me.firstName}: ${ib.first.context} Ask ${first.firstName}: "${ib.first.ask}"', copilot: true),
    ]);
    progress.award(XpSource.joinSquad, p.name);
    _unlock(Achievements.soloToSquad);
    quest = QuestRun(Seed.festivalQuest);
    _celebrations.add(Celebration('SQUAD UP!', p.name, '${p.members.length} people, ${p.percent}% in sync'));
    notifyListeners();

    _later(const Duration(milliseconds: 1200),
        () => s.chat.add(ChatLine(others[0].id, 'Hey all! First time going to Neon Nights, so glad this exists 🙌')));
    if (others.length > 1) {
      _later(const Duration(milliseconds: 2600),
          () => s.chat.add(ChatLine(others[1].id, 'Lantern Gate at 4:30 works. I\'ll be the one with the film camera.')));
    }
    if (others.length > 2) {
      _later(const Duration(milliseconds: 4200), () => s.chat.add(ChatLine(others[2].id, 'Count me in! Food trucks first?')));
    }
  }

  void sendChat(String text) {
    final s = squad;
    if (s == null || text.trim().isEmpty) return;
    s.chat.add(ChatLine(me.id, text.trim()));
    notifyListeners();
  }

  void toggleLocationShare() {
    final s = squad;
    if (s == null) return;
    if (!s.sharingLocation.remove(me.id)) s.sharingLocation.add(me.id);
    notifyListeners();
  }

  /// Checks me in at the meetup point. The rest of the squad arrives over
  /// the next few seconds in the demo.
  void checkIn() {
    final s = squad;
    if (s == null || s.arrived.contains(me.id)) return;
    s.arrived.add(me.id);
    s.sharingLocation.add(me.id);
    progress.award(XpSource.attend, s.event.title);
    _unlock(Achievements.firstTimer);
    notifyListeners();
    final others = s.others(me.id);
    for (var i = 0; i < others.length; i++) {
      final id = others[i].id;
      _later(Duration(milliseconds: 700 + 650 * i), () {
        s.arrived.add(id);
        s.sharingLocation.add(id);
        if (s.arrived.length == s.members.length) {
          _completeStep('gather', me.id);
          s.chat.add(ChatLine('copilot', 'Everyone\'s at ${s.meetupPoint}. Your first quest stop is unlocked.', copilot: true));
        }
      });
    }
  }

  bool get allArrived => squad != null && squad!.arrived.length == squad!.members.length;

  /// People in the squad I had no tie to before today.
  List<Student> get newPeople {
    final s = squad;
    if (s == null) return [];
    return s.others(me.id).where((m) => !_initialFriends.contains(m.id)).toList();
  }

  void discoWith(String id) {
    _edge(me.id, id, EdgeKind.questedWith);
    progress.award(XpSource.meetNew, student(id).firstName);
    _completeStep('disco', me.id);
    notifyListeners();
  }

  /// Returns whether the answer was right.
  bool answerQuiz(int choice) {
    final step = Seed.festivalQuest.steps.firstWhere((s) => s.id == 'quiz');
    final ok = choice == step.answer;
    if (ok) _completeStep('quiz', me.id);
    notifyListeners();
    return ok;
  }

  void snapMural() {
    final s = squad!;
    memories.add(Memory(me.id, '${s.name} at the Mural Wall', MemoryKind.photo));
    progress.award(XpSource.memory, 'Mural Wall portrait');
    _completeStep('mural', s.others(me.id).first.id);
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
    progress.award(XpSource.welcomeSolo, student(id).firstName);
    _completeStep('recruit', me.id);
    notifyListeners();
  }

  void _completeStep(String stepId, String by) {
    final q = quest;
    if (q == null || q.isDone(stepId)) return;
    progress.award(XpSource.questStep, q.quest.steps.firstWhere((s) => s.id == stepId).title);
    if (q.complete(stepId, by)) _finishQuest();
  }

  void _finishQuest() {
    final s = squad!;
    final q = quest!.quest;
    progress.award(XpSource.questComplete, q.title);
    _unlock(Achievements.questCrew);
    // Shared reward: the whole squad gets quested-with ties.
    for (var i = 0; i < s.members.length; i++) {
      for (var j = i + 1; j < s.members.length; j++) {
        _edge(s.members[i].id, s.members[j].id, EdgeKind.questedWith);
      }
    }
    final follow = s.event.followUpId;
    if (follow != null) unlockedEvents.add(follow);
    _celebrations.add(Celebration('QUEST COMPLETE!', q.title, '+${q.xp} XP for everyone · ${q.collectible}'));
    s.chat.add(ChatLine('copilot',
        'Quest complete! ${s.name} unlocked ${follow == null ? 'a new storyline' : event(follow).title}. Want me to hold five spots?',
        copilot: true));
  }

  // --------------------------------------------------------- afterstory

  /// I opt in to staying connected. They opt in (or not) on their side;
  /// details reveal only when both have.
  void askToConnect(String id) {
    if ((exchanges[id] ?? ExchangeState.none) != ExchangeState.none) return;
    exchanges[id] = ExchangeState.asked;
    notifyListeners();
    // Arjun prefers to keep it at the squad for now: consent goes both ways.
    final accepts = id != 'arjun';
    _later(Duration(milliseconds: 900 + (id.hashCode % 5) * 250), () {
      exchanges[id] = accepts ? ExchangeState.mutual : ExchangeState.declined;
      if (accepts) {
        _edge(me.id, id, EdgeKind.connected);
        progress.award(XpSource.connect, student(id).firstName);
        final n = exchanges.values.where((e) => e == ExchangeState.mutual).length;
        if (n >= 3) _unlock(Achievements.socialButterfly);
      }
    });
  }

  String handleFor(String id) {
    final s = student(id);
    return '@${s.firstName.toLowerCase()}.${s.name.split(' ').last.toLowerCase().substring(0, 3)}';
  }

  void addMemory(String text, MemoryKind kind) {
    if (text.trim().isEmpty) return;
    memories.add(Memory(me.id, text.trim(), kind));
    progress.award(XpSource.memory, 'Memory wall');
    notifyListeners();
  }

  void stampPassport() {
    if (stamped) return;
    final s = squad;
    if (s == null) return;
    stamped = true;
    progress.stamps.add(PassportStamp(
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
    ));
    progress.award(XpSource.leadSquad, 'Kept ${s.name} together');
    _celebrations.add(Celebration('STAMPED!', s.event.title, 'Added to your passport'));
    notifyListeners();
  }

  void reset() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    registered.clear();
    viewedEvents.clear();
    viewedPeopleFor.clear();
    waved.clear();
    wavesBack.clear();
    squad = null;
    quest = null;
    exchanges.clear();
    memories.clear();
    unlockedEvents.clear();
    newEdgeKeys.clear();
    _celebrations.clear();
    recruitedId = null;
    stamped = false;
    onboarded = false;
    _build();
    notifyListeners();
  }

  // ------------------------------------------------------------ helpers

  void _edge(String a, String b, EdgeKind k) {
    final isNew = graph.edgeBetween(a, b, k) == null;
    graph.link(a, b, k);
    if (isNew) newEdgeKeys.add(edgeKey(a, b, k));
  }

  static String edgeKey(String a, String b, EdgeKind k) {
    final x = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
    return '$x|${k.name}';
  }

  void _unlock(Achievement a) {
    progress.unlock(a);
  }
}

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  static AppStore read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<StoreScope>()!.widget as StoreScope).notifier!;
}
