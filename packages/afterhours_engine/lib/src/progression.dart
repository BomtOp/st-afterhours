/// Collaborative quests, real-world XP, achievements and the event passport.
/// Rewards are for things that make real connections happen, never for
/// opening the app.
library;

enum QuestStepKind {
  /// Everyone checks in at the same spot.
  meetup,

  /// Needs a squad member who wasn't in your friend graph before.
  withSomeoneNew,

  /// Answer together; any member can submit.
  quiz,

  /// Take a squad photo at an activity area.
  photo,

  /// Bring in someone from outside the squad.
  recruit,
}

class QuestStep {
  final String id;
  final String title;
  final String hint;
  final QuestStepKind kind;
  final String? area;

  /// For quiz steps.
  final String? question;
  final List<String> options;
  final int? answer;

  const QuestStep({
    required this.id,
    required this.title,
    required this.hint,
    required this.kind,
    this.area,
    this.question,
    this.options = const [],
    this.answer,
  });
}

class Quest {
  final String id;
  final String eventId;
  final String title;
  final String blurb;
  final List<QuestStep> steps;
  final int xp;
  final String achievementId;
  final String collectible;
  const Quest({
    required this.id,
    required this.eventId,
    required this.title,
    required this.blurb,
    required this.steps,
    required this.xp,
    required this.achievementId,
    required this.collectible,
  });
}

/// Progress of one squad on one quest. Progress is shared: one member
/// completing a step completes it for the squad.
class QuestRun {
  final Quest quest;
  final Map<String, String> completedBy = {}; // stepId -> studentId
  DateTime? finishedAt;
  QuestRun(this.quest);

  bool isDone(String stepId) => completedBy.containsKey(stepId);
  double get progress => completedBy.length / quest.steps.length;
  bool get finished => completedBy.length == quest.steps.length;

  /// Marks a step; returns true when this completes the quest.
  bool complete(String stepId, String byStudent) {
    if (finished) return false;
    completedBy[stepId] = byStudent;
    if (finished) {
      finishedAt = DateTime.now();
      return true;
    }
    return false;
  }
}

enum XpSource {
  attend(40, 'Attended an event'),
  joinSquad(30, 'Joined a squad'),
  leadSquad(25, 'Organised a squad'),
  meetNew(20, 'Met someone new'),
  questStep(15, 'Completed a quest step'),
  questComplete(60, 'Finished a collaborative quest'),
  connect(25, 'Stayed connected after an event'),
  welcomeSolo(35, 'Welcomed a solo attendee'),
  memory(10, 'Added to the memory wall'),
  community(20, 'Joined a community');

  final int xp;
  final String label;
  const XpSource(this.xp, this.label);
}

class XpEntry {
  final XpSource source;
  final int xp;
  final String detail;
  final DateTime at;
  XpEntry(this.source, this.detail, {int? xp, DateTime? at})
      : xp = xp ?? source.xp,
        at = at ?? DateTime.now();
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon; // name of an icon the app maps
  const Achievement(this.id, this.title, this.description, this.icon);
}

abstract final class Achievements {
  static const firstTimer = Achievement('first_timer', 'First Timer', 'Attend your first event', 'ticket');
  static const socialButterfly =
      Achievement('social_butterfly', 'Social Butterfly', 'Make 3 new connections', 'butterfly');
  static const squadLeader = Achievement('squad_leader', 'Squad Leader', 'Organise a squad', 'flag');
  static const explorer = Achievement('explorer', 'Explorer', 'Attend events in 3 categories', 'compass');
  static const connector =
      Achievement('connector', 'Connector', 'Introduce two people who become connected', 'link');
  static const soloToSquad =
      Achievement('solo_to_squad', 'Solo to Squad', 'Arrive alone, leave with a squad', 'group');
  static const questCrew = Achievement('quest_crew', 'Quest Crew', 'Finish a collaborative quest together', 'star');
  static const streak3 = Achievement('streak_3', 'Squad Streak x3', '3 events with the same squad', 'flame');

  static const all = [firstTimer, socialButterfly, squadLeader, explorer, connector, soloToSquad, questCrew, streak3];
  static Achievement byId(String id) => all.firstWhere((a) => a.id == id);
}

/// Level curve: each level needs a bit more than the last.
abstract final class Levels {
  static int xpFor(int level) => level <= 1 ? 0 : (60 * (level - 1) * (level + 2) ~/ 2);
  static int levelOf(int xp) {
    var l = 1;
    while (xpFor(l + 1) <= xp) {
      l++;
    }
    return l;
  }

  static double progressIn(int xp) {
    final l = levelOf(xp);
    final lo = xpFor(l), hi = xpFor(l + 1);
    return (xp - lo) / (hi - lo);
  }

  static const titles = ['Newcomer', 'Regular', 'Explorer', 'Connector', 'Scene Maker', 'Legend'];
  static String titleOf(int xp) => titles[(levelOf(xp) - 1).clamp(0, titles.length - 1)];
}

/// One stamp in the passport: an event and what happened there.
class PassportStamp {
  final String eventId;
  final String eventTitle;
  final DateTime date;
  final String? squadName;
  final List<String> peopleMet;
  final String? collectible;
  final List<String> memories;
  PassportStamp({
    required this.eventId,
    required this.eventTitle,
    required this.date,
    this.squadName,
    this.peopleMet = const [],
    this.collectible,
    this.memories = const [],
  });
}

class Progress {
  final List<XpEntry> log = [];
  final Set<String> unlocked = {};
  final List<PassportStamp> stamps = [];

  int get xp => log.fold(0, (a, e) => a + e.xp);
  int get level => Levels.levelOf(xp);

  XpEntry award(XpSource s, String detail) {
    final e = XpEntry(s, detail);
    log.add(e);
    return e;
  }

  /// Unlocks [a]; returns true if it was new.
  bool unlock(Achievement a) => unlocked.add(a.id);
}
