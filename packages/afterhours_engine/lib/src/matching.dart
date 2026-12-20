/// Compatibility matching, vibe prediction, event discovery, squad
/// formation and icebreakers. Every score comes with readable reasons so
/// the app can always say *why*.
library;

import 'dart:math' as math;

import 'graph.dart';
import 'models.dart';

/// Weights for person-to-person compatibility. They sum to 1.
abstract final class MatchWeights {
  static const interests = 0.34;
  static const energy = 0.22;
  static const eventFit = 0.12;
  static const availability = 0.10;
  static const location = 0.06;
  static const graph = 0.16;
}

/// How well two social energies sit together at the same event, 0..1.
/// Symmetric. Same energy is best; some pairs complement each other.
double energyFit(SocialEnergy a, SocialEnergy b) {
  if (a == b) return 1;
  const pairs = <(SocialEnergy, SocialEnergy), double>{
    (SocialEnergy.meetNew, SocialEnergy.highlySocial): 0.85,
    (SocialEnergy.chill, SocialEnergy.creative): 0.7,
    (SocialEnergy.meetNew, SocialEnergy.creative): 0.75,
    (SocialEnergy.chill, SocialEnergy.meetNew): 0.6,
    (SocialEnergy.highlySocial, SocialEnergy.competitive): 0.6,
    (SocialEnergy.creative, SocialEnergy.competitive): 0.45,
    (SocialEnergy.meetNew, SocialEnergy.competitive): 0.5,
    (SocialEnergy.highlySocial, SocialEnergy.creative): 0.55,
    (SocialEnergy.chill, SocialEnergy.highlySocial): 0.3,
    (SocialEnergy.chill, SocialEnergy.competitive): 0.25,
  };
  return pairs[(a, b)] ?? pairs[(b, a)] ?? 0.4;
}

class Compatibility {
  final Student other;
  final double score;
  final List<Reason> reasons;
  final Set<String> sharedInterests;
  final SocialPath? path;
  const Compatibility(this.other, this.score, this.reasons, this.sharedInterests, this.path);
  int get percent => (score * 100).round();
}

class EventPick {
  final Event event;
  final double score;
  final List<Reason> reasons;
  final Map<Vibe, double> vibe;

  /// Compatible attendees who are also going alone and open to company.
  final List<Compatibility> soloMatches;
  const EventPick(this.event, this.score, this.reasons, this.vibe, this.soloMatches);
  Vibe get topVibe => vibe.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  int get percent => (score * 100).round();
}

class SquadProposal {
  final List<Student> members;

  /// Mean pairwise compatibility, 0..1.
  final double cohesion;
  final List<String> sharedInterests;
  final String name;
  const SquadProposal(this.members, this.cohesion, this.sharedInterests, this.name);
  int get percent => (cohesion * 100).round();
}

class SocialEngine {
  final SocialGraph graph;
  final Map<String, Student> students;
  final Map<String, Event> events;
  final Map<String, Interest> interests;
  final List<Attendance> attendance;

  SocialEngine({
    required this.graph,
    required this.students,
    required this.events,
    required this.interests,
    required this.attendance,
  });

  String _label(String interestId) => interests[interestId]?.label ?? interestId;

  // ---------------------------------------------------------------- people

  /// Compatibility of [a] and [b], optionally in the context of [event].
  Compatibility compatibility(Student a, Student b, {Event? event}) {
    final shared = a.interests.intersection(b.interests);
    final union = a.interests.union(b.interests);
    final jaccard = union.isEmpty ? 0.0 : shared.length / union.length;
    // Jaccard punishes broad profiles; lift it so 3-4 shared interests
    // already read as a strong overlap.
    final interestScore = math.min(1.0, math.sqrt(jaccard) * 1.25);

    final eFit = energyFit(a.energy, b.energy);

    double eventFit = 0.5;
    if (event != null) {
      final ta = a.interests.intersection(event.tags).length;
      final tb = b.interests.intersection(event.tags).length;
      eventFit = math.min(1.0, (math.min(ta, tb) + 0.5) / 2.5);
    }

    final slots = a.availability.intersection(b.availability).length;
    final avail = math.min(1.0, slots / 2);
    final loc = 1 - math.min(1.0, (a.zone - b.zone).abs() / 4);
    final prox = graph.proximity(a.id, b.id);
    final path = prox > 0 ? graph.pathBetween(a.id, b.id, maxDepth: 3) : null;

    final score = MatchWeights.interests * interestScore +
        MatchWeights.energy * eFit +
        MatchWeights.eventFit * eventFit +
        MatchWeights.availability * avail +
        MatchWeights.location * loc +
        MatchWeights.graph * prox;

    final reasons = <Reason>[];
    if (shared.isNotEmpty) {
      final names = shared.take(3).map(_label).toList();
      reasons.add(Reason('You both love ${_joinNice(names)}', MatchWeights.interests * interestScore));
    }
    if (eFit >= 0.85) {
      reasons.add(Reason('Same energy: ${b.energy.label.toLowerCase()}', MatchWeights.energy * eFit));
    } else if (eFit >= 0.6) {
      reasons.add(Reason('Your vibes complement: ${a.energy.label.toLowerCase()} + ${b.energy.label.toLowerCase()}',
          MatchWeights.energy * eFit));
    }
    if (path != null && path.length >= 2) {
      final via = graph.node(path.nodeIds[1])?.label ?? '';
      final viaKind = graph.node(path.nodeIds[1])?.kind;
      if (viaKind == NodeKind.student) {
        reasons.add(Reason('You both know $via', MatchWeights.graph * prox));
      } else if (viaKind == NodeKind.event) {
        reasons.add(Reason('You were both at $via', MatchWeights.graph * prox));
      } else if (viaKind == NodeKind.squad) {
        reasons.add(Reason('Squadded together in $via', MatchWeights.graph * prox));
      }
    }
    if (slots >= 2) reasons.add(Reason('Free at the same times', MatchWeights.availability * avail));
    if (loc >= 0.75) reasons.add(Reason('Lives close by on campus', MatchWeights.location * loc));
    reasons.sort((x, y) => y.weight.compareTo(x.weight));

    return Compatibility(b, score.clamp(0, 1).toDouble(), reasons, shared, path);
  }

  List<Attendance> attendeesOf(String eventId) => attendance.where((x) => x.eventId == eventId).toList();

  bool isAttending(String studentId, String eventId) =>
      attendance.any((x) => x.studentId == studentId && x.eventId == eventId);

  /// "Find My People": attendees of [event] ranked by compatibility with
  /// [me]. With [soloOnly], only those who came alone and want company.
  List<Compatibility> findMyPeople(Student me, Event event, {bool soloOnly = false}) {
    final out = <Compatibility>[];
    for (final a in attendeesOf(event.id)) {
      if (a.studentId == me.id) continue;
      if (soloOnly && !(a.solo && a.lookingForCompany)) continue;
      final s = students[a.studentId];
      if (s == null) continue;
      out.add(compatibility(me, s, event: event));
    }
    out.sort((x, y) => y.score.compareTo(x.score));
    return out;
  }

  // ---------------------------------------------------------------- vibes

  static const _vibeWords = <Vibe, List<String>>{
    Vibe.chill: ['acoustic', 'lounge', 'picnic', 'sunset', 'tea', 'slow', 'relax', 'unplugged', 'stargaz', 'chill'],
    Vibe.social: ['meet', 'mixer', 'social', 'networking', 'together', 'community', 'friends', 'party', 'potluck'],
    Vibe.competitive: ['tournament', 'compete', 'challenge', 'race', 'quiz', 'league', 'versus', 'prize', 'hackathon', 'battle'],
    Vibe.creative: ['build', 'design', 'workshop', 'make', 'jam', 'paint', 'create', 'craft', 'improv', 'zine', 'hack'],
    Vibe.highEnergy: ['festival', 'dance', 'headline', 'rave', 'live', 'crowd', 'stage', 'loud', 'mosh', 'night'],
  };

  static const _categoryVibe = <EventCategory, Vibe>{
    EventCategory.music: Vibe.highEnergy,
    EventCategory.tech: Vibe.creative,
    EventCategory.sport: Vibe.competitive,
    EventCategory.arts: Vibe.creative,
    EventCategory.culture: Vibe.social,
    EventCategory.food: Vibe.social,
    EventCategory.gaming: Vibe.competitive,
    EventCategory.outdoors: Vibe.chill,
  };

  /// Predicts the atmosphere of [e] from its description, activities,
  /// category and the energies of the people going. Returns a distribution.
  Map<Vibe, double> predictVibe(Event e) {
    final text = '${e.title} ${e.description} ${e.activities.map((a) => a.name).join(' ')}'.toLowerCase();
    final raw = {for (final v in Vibe.values) v: 0.2};
    _vibeWords.forEach((v, words) {
      for (final w in words) {
        if (text.contains(w)) raw[v] = raw[v]! + 1;
      }
    });
    raw[_categoryVibe[e.category]!] = raw[_categoryVibe[e.category]!]! + 1.5;
    // The crowd shapes the night.
    for (final a in attendeesOf(e.id)) {
      final s = students[a.studentId];
      if (s == null) continue;
      final v = switch (s.energy) {
        SocialEnergy.chill => Vibe.chill,
        SocialEnergy.meetNew => Vibe.social,
        SocialEnergy.highlySocial => Vibe.highEnergy,
        SocialEnergy.competitive => Vibe.competitive,
        SocialEnergy.creative => Vibe.creative,
      };
      raw[v] = raw[v]! + 0.15;
    }
    final total = raw.values.fold<double>(0, (a, b) => a + b);
    return raw.map((k, v) => MapEntry(k, v / total));
  }

  static Vibe energyToVibe(SocialEnergy e) => switch (e) {
        SocialEnergy.chill => Vibe.chill,
        SocialEnergy.meetNew => Vibe.social,
        SocialEnergy.highlySocial => Vibe.highEnergy,
        SocialEnergy.competitive => Vibe.competitive,
        SocialEnergy.creative => Vibe.creative,
      };

  // ---------------------------------------------------------------- events

  /// AI Event Discovery: ranks [candidates] for [me] on interests, budget,
  /// schedule, atmosphere and the social pull of who else is going.
  List<EventPick> recommendEvents(Student me, {Iterable<Event>? candidates}) {
    final pool = candidates ?? events.values;
    final viaFriends = graph.interestsViaFriends(me.id);
    final friends = graph.friendsOf(me.id);
    final out = <EventPick>[];
    for (final e in pool) {
      final tagHit = me.interests.intersection(e.tags);
      final interest = math.min(1.0, tagHit.length / 2.5);
      final discovery = math.min(1.0, e.tags.where(viaFriends.containsKey).length / 2);
      final budget = e.price <= me.budget * 0.25 ? 1.0 : e.price <= me.budget * 0.5 ? 0.6 : 0.2;
      final schedule = me.availability.contains(e.slot) ? 1.0 : 0.3;
      final vibe = predictVibe(e);
      final atmosphere = math.min(1.0, vibe[energyToVibe(me.energy)]! * 3.2);

      final solos = findMyPeople(me, e, soloOnly: true).where((c) => c.score >= 0.5).toList();
      final friendsGoing = attendeesOf(e.id).where((a) => friends.contains(a.studentId)).length;
      final social = math.min(1.0, solos.length / 4 + friendsGoing * 0.3);

      final score = 0.36 * interest +
          0.06 * discovery +
          0.10 * budget +
          0.12 * schedule +
          0.16 * atmosphere +
          0.20 * social;

      final reasons = <Reason>[];
      if (tagHit.isNotEmpty) {
        reasons.add(Reason('Matches your love of ${_joinNice(tagHit.take(2).map(_label).toList())}', 0.36 * interest));
      }
      if (solos.isNotEmpty) {
        reasons.add(Reason('${solos.length} compatible ${solos.length == 1 ? 'person is' : 'people are'} going solo and want company',
            0.20 * social));
      }
      if (friendsGoing > 0) {
        reasons.add(Reason('$friendsGoing of your people ${friendsGoing == 1 ? 'is' : 'are'} going', 0.2 * social));
      }
      if (atmosphere >= 0.7) {
        reasons.add(Reason('The vibe fits how you like to go out: ${me.energy.label.toLowerCase()}', 0.16 * atmosphere));
      }
      if (schedule == 1) reasons.add(Reason('You\'re free then', 0.12 * schedule));
      if (e.price == 0) {
        reasons.add(const Reason('Free entry', 0.05));
      } else if (budget == 1) {
        reasons.add(const Reason('Well within budget', 0.05));
      }
      if (discovery > 0 && tagHit.isEmpty) {
        reasons.add(Reason('Popular with people you\'ve squadded with', 0.06 * discovery));
      }
      reasons.sort((x, y) => y.weight.compareTo(x.weight));
      out.add(EventPick(e, score.clamp(0, 1).toDouble(), reasons, vibe, solos));
    }
    out.sort((x, y) => y.score.compareTo(x.score));
    return out;
  }

  // ---------------------------------------------------------------- squads

  /// Squad Formation Engine: builds the most cohesive squad around [me]
  /// from attendees of [event] who came solo and want company. Greedy
  /// growth on mean pairwise compatibility, then one improving swap pass.
  /// People in [keep] (mutual waves) are seated first and never swapped out.
  SquadProposal formSquad(Student me, Event event,
      {int size = 5, Set<String> exclude = const {}, Set<String> keep = const {}}) {
    final pool = findMyPeople(me, event, soloOnly: true)
        .map((c) => c.other)
        .where((s) => !exclude.contains(s.id))
        .toList();
    final squad = <Student>[me];
    for (final id in keep) {
      if (squad.length >= size) break;
      final i = pool.indexWhere((s) => s.id == id);
      if (i >= 0) squad.add(pool.removeAt(i));
    }
    final fixed = squad.length;
    double pair(Student a, Student b) => compatibility(a, b, event: event).score;
    double gain(Student s) => squad.map((m) => pair(m, s)).reduce((a, b) => a + b) / squad.length;

    while (squad.length < size && pool.isNotEmpty) {
      pool.sort((a, b) => gain(b).compareTo(gain(a)));
      final best = pool.removeAt(0);
      if (squad.length >= 3 && gain(best) < 0.45) break; // don't pad with poor fits
      squad.add(best);
    }

    // One swap pass: try replacing each non-me member with a pool member.
    double cohesion(List<Student> g) {
      var t = 0.0, n = 0;
      for (var i = 0; i < g.length; i++) {
        for (var j = i + 1; j < g.length; j++) {
          t += pair(g[i], g[j]);
          n++;
        }
      }
      return n == 0 ? 0 : t / n;
    }

    var best = cohesion(squad);
    for (var i = fixed; i < squad.length; i++) {
      for (var k = 0; k < pool.length; k++) {
        final trial = [...squad]..[i] = pool[k];
        final c = cohesion(trial);
        if (c > best + 1e-9) {
          final out = squad[i];
          squad[i] = pool[k];
          pool[k] = out;
          best = c;
        }
      }
    }

    final counts = <String, int>{};
    for (final m in squad) {
      for (final i in m.interests) {
        counts[i] = (counts[i] ?? 0) + 1;
      }
    }
    final shared = counts.entries.where((e) => e.value >= 2).toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = shared.map((e) => e.key).toList();
    return SquadProposal(squad, best, top.map(_label).toList(), squadName(top, event));
  }

  String squadName(List<String> topInterests, Event e) {
    const adjectives = ['Midnight', 'Neon', 'Afterglow', 'Static', 'Velvet', 'Lucky', 'Electric', 'Paper'];
    const nouns = {
      InterestCategory.music: 'Echoes',
      InterestCategory.gaming: 'Respawns',
      InterestCategory.tech: 'Debuggers',
      InterestCategory.sport: 'Sprinters',
      InterestCategory.arts: 'Doodlers',
      InterestCategory.food: 'Snack Squad',
      InterestCategory.outdoors: 'Wanderers',
      InterestCategory.culture: 'Storytellers',
    };
    final cat = topInterests.isEmpty ? null : interests[topInterests.first]?.category;
    final adj = adjectives[e.id.codeUnits.fold<int>(0, (a, b) => a + b) % adjectives.length];
    return '$adj ${nouns[cat] ?? 'Crew'}';
  }

  // ---------------------------------------------------------- icebreakers

  /// Icebreaker Engine: personalised openers from what two people share
  /// and where they are going.
  List<Icebreaker> icebreakers(Student me, Student other, {Event? event}) {
    // Lead with what they share that this event is about.
    final tags = event?.tags ?? const <String>{};
    final shared = me.interests.intersection(other.interests).toList()
      ..sort((a, b) {
        final t = (tags.contains(b) ? 1 : 0) - (tags.contains(a) ? 1 : 0);
        return t != 0 ? t : a.compareTo(b);
      });
    final out = <Icebreaker>[];
    final where = event == null ? 'the same event' : event.title;
    for (final id in shared.take(3)) {
      final i = interests[id];
      if (i == null) continue;
      final l = i.label.toLowerCase();
      out.add(switch (i.category) {
        InterestCategory.music => Icebreaker(
            'You both love $l and are going to $where.', 'What\'s the best live set you\'ve ever seen?'),
        InterestCategory.gaming =>
          Icebreaker('${other.firstName} plays $l too.', 'What are you grinding right now? Squad up after?'),
        InterestCategory.tech =>
          Icebreaker('You\'re both into $l.', 'What would you build in a weekend if nothing could break?'),
        InterestCategory.sport => Icebreaker('Fellow $l fan.', 'What\'s your most chaotic match story?'),
        InterestCategory.arts =>
          Icebreaker('You\'re both into $l.', 'What are you working on at the moment? Want to swap work later?'),
        InterestCategory.food =>
          Icebreaker('${other.firstName} is a $l person too.', 'What\'s your one non-negotiable spot near campus?'),
        InterestCategory.outdoors =>
          Icebreaker('You both like $l.', 'Where would you go if we all had a free Saturday?'),
        InterestCategory.culture => Icebreaker('Shared love of $l.', 'What got you into it?'),
      });
    }
    if (out.isEmpty) {
      out.add(Icebreaker('You\'re both going to $where.', 'What made you pick it, and what are you catching first?'));
    }
    if (me.energy == other.energy) {
      out.add(Icebreaker('You\'re both here to ${me.energy.label.toLowerCase()}.',
          'Want to grab a spot together before it gets busy?'));
    }
    return out;
  }
}

/// A conversation starter: the shared context, and the question to ask.
class Icebreaker {
  final String context;
  final String ask;
  const Icebreaker(this.context, this.ask);
  @override
  String toString() => '$context Ask: "$ask"';
}

String _joinNice(List<String> xs) {
  final l = xs.map((s) => s.toLowerCase()).toList();
  if (l.isEmpty) return '';
  if (l.length == 1) return l.first;
  return '${l.sublist(0, l.length - 1).join(', ')} and ${l.last}';
}
