/// A snapshot of everything the engine reasons over, from the seed or from
/// the live database. Rows use the database's column names.
library;

import 'graph.dart';
import 'models.dart';
import 'progression.dart';

class Tie {
  final String a;
  final String b;
  final EdgeKind kind;
  const Tie(this.a, this.b, this.kind);
}

class World {
  final List<Student> students;
  final List<Event> events;
  final List<Attendance> attendance;
  final List<Interest> interests;
  final List<GraphNode> extraNodes;
  final List<Tie> ties;
  final List<Quest> quests;

  /// Which events are hidden until a squad unlocks them.
  final Set<String> lockedEvents;

  const World({
    required this.students,
    required this.events,
    required this.attendance,
    required this.interests,
    this.extraNodes = const [],
    this.ties = const [],
    this.quests = const [],
    this.lockedEvents = const {},
  });

  Quest? questFor(String eventId) {
    for (final q in quests) {
      if (q.eventId == eventId) return q;
    }
    return null;
  }

  SocialGraph buildGraph() {
    final g = SocialGraph();
    for (final i in interests) {
      g.addNode(GraphNode(i.id, NodeKind.interest, i.label));
    }
    for (final s in students) {
      g.addNode(GraphNode(s.id, NodeKind.student, s.firstName));
      for (final i in s.interests) {
        if (g.node(i) != null) g.link(s.id, i, EdgeKind.likes);
      }
    }
    for (final e in events) {
      g.addNode(GraphNode(e.id, NodeKind.event, e.title));
    }
    for (final n in extraNodes) {
      g.addNode(n);
    }
    for (final a in attendance) {
      if (g.node(a.studentId) != null && g.node(a.eventId) != null) {
        g.link(a.studentId, a.eventId, EdgeKind.attends);
      }
    }
    for (final e in events) {
      if (e.followUpId != null && g.node(e.followUpId!) != null) g.link(e.id, e.followUpId!, EdgeKind.unlocks);
    }
    for (final t in ties) {
      if (g.node(t.a) != null && g.node(t.b) != null) g.link(t.a, t.b, t.kind);
    }
    return g;
  }

  // ------------------------------------------------------------ rows

  static T _enum<T extends Enum>(List<T> values, Object? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  static List<String> _strings(Object? v) => v == null ? const [] : (v as List).map((e) => '$e').toList();

  static Student studentFromRow(Map<String, dynamic> r) => Student(
        id: r['id'] as String,
        name: r['name'] as String,
        course: (r['course'] ?? '') as String,
        year: (r['year'] ?? 1) as int,
        interests: _strings(r['interests']).toSet(),
        energy: _enum(SocialEnergy.values, r['energy'], SocialEnergy.meetNew),
        availability: _strings(r['availability']).map((s) => _enum(Slot.values, s, Slot.satEve)).toSet(),
        zone: (r['zone'] ?? 0) as int,
        budget: (r['budget'] ?? 1500) as int,
        reputation: ((r['reputation'] ?? 0.6) as num).toDouble(),
      );

  static Map<String, dynamic> studentToRow(Student s) => {
        'id': s.id,
        'name': s.name,
        'course': s.course,
        'year': s.year,
        'interests': s.interests.toList(),
        'energy': s.energy.name,
        'availability': s.availability.map((e) => e.name).toList(),
        'zone': s.zone,
        'budget': s.budget,
        'reputation': s.reputation,
      };

  static Event eventFromRow(Map<String, dynamic> r) => Event(
        id: r['id'] as String,
        title: r['title'] as String,
        category: _enum(EventCategory.values, r['category'], EventCategory.music),
        tags: _strings(r['tags']).toSet(),
        venue: r['venue'] as String,
        slot: _enum(Slot.values, r['slot'], Slot.satEve),
        startsAt: DateTime.parse(r['starts_at'] as String).toLocal(),
        price: (r['price'] ?? 0) as int,
        description: (r['description'] ?? '') as String,
        activities: [
          for (final a in (r['activities'] as List? ?? const []))
            Activity((a as Map)['name'] as String, a['area'] as String),
        ],
        capacity: (r['capacity'] ?? 200) as int,
        followUpId: r['follow_up_id'] as String?,
      );

  static Map<String, dynamic> eventToRow(Event e, {bool locked = false}) => {
        'id': e.id,
        'title': e.title,
        'category': e.category.name,
        'tags': e.tags.toList(),
        'venue': e.venue,
        'slot': e.slot.name,
        'starts_at': e.startsAt.toUtc().toIso8601String(),
        'price': e.price,
        'description': e.description,
        'activities': [
          for (final a in e.activities) {'name': a.name, 'area': a.area}
        ],
        'capacity': e.capacity,
        'follow_up_id': e.followUpId,
        'locked': locked,
      };

  static Attendance attendanceFromRow(Map<String, dynamic> r) => Attendance(
        r['user_id'] as String,
        r['event_id'] as String,
        solo: (r['solo'] ?? false) as bool,
        lookingForCompany: (r['looking'] ?? false) as bool,
      );

  static Quest questFromRow(Map<String, dynamic> r) => Quest(
        id: r['id'] as String,
        eventId: r['event_id'] as String,
        title: r['title'] as String,
        blurb: r['blurb'] as String,
        xp: r['xp'] as int,
        achievementId: r['achievement_id'] as String,
        collectible: r['collectible'] as String,
        steps: [
          for (final s in (r['steps'] as List))
            QuestStep(
              id: (s as Map)['id'] as String,
              title: s['title'] as String,
              hint: s['hint'] as String,
              kind: _enum(QuestStepKind.values, s['kind'], QuestStepKind.meetup),
              area: s['area'] as String?,
              question: s['question'] as String?,
              options: _strings(s['options']),
              answer: s['answer'] as int?,
            ),
        ],
      );

  static Map<String, dynamic> questToRow(Quest q) => {
        'id': q.id,
        'event_id': q.eventId,
        'title': q.title,
        'blurb': q.blurb,
        'xp': q.xp,
        'achievement_id': q.achievementId,
        'collectible': q.collectible,
        'steps': [
          for (final s in q.steps)
            {
              'id': s.id,
              'title': s.title,
              'hint': s.hint,
              'kind': s.kind.name,
              'area': s.area,
              if (s.question != null) 'question': s.question,
              if (s.options.isNotEmpty) 'options': s.options,
              if (s.answer != null) 'answer': s.answer,
            }
        ],
      };

  static GraphNode nodeFromRow(Map<String, dynamic> r) =>
      GraphNode(r['id'] as String, _enum(NodeKind.values, r['kind'], NodeKind.community), r['label'] as String);

  static Tie tieFromRow(Map<String, dynamic> r) =>
      Tie(r['a'] as String, r['b'] as String, _enum(EdgeKind.values, r['kind'], EdgeKind.connected));
}
