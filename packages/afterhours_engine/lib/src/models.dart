/// Core data types for the AFTERHOURS social engine.
library;

/// How a student wants to experience an event. Matching uses this as much
/// as the event itself: two people at the same gig can want very different
/// nights.
enum SocialEnergy {
  chill('Chill & casual'),
  meetNew('Meet new people'),
  highlySocial('Highly social'),
  competitive('Competitive'),
  creative('Creative & collaborative');

  final String label;
  const SocialEnergy(this.label);
}

enum InterestCategory { music, gaming, tech, sport, arts, food, outdoors, culture }

class Interest {
  final String id;
  final String label;
  final InterestCategory category;
  const Interest(this.id, this.label, this.category);

  @override
  bool operator ==(Object other) => other is Interest && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

enum EventCategory { music, tech, sport, arts, culture, food, gaming, outdoors }

/// Predicted atmosphere of an event.
enum Vibe { chill, social, competitive, creative, highEnergy }

/// Rough time slots for availability matching.
enum Slot { friEve, satDay, satEve, sunDay, weekdayEve }

class Student {
  final String id;
  final String name;
  final String course;
  final int year;
  final Set<String> interests;
  final SocialEnergy energy;
  final Set<Slot> availability;

  /// Campus zone index; nearby zones are easier to meet up from.
  final int zone;

  /// Monthly event budget in rupees.
  final int budget;

  /// 0..1, earned from verified positive interactions, never follower counts.
  final double reputation;

  const Student({
    required this.id,
    required this.name,
    required this.course,
    required this.year,
    required this.interests,
    required this.energy,
    required this.availability,
    this.zone = 0,
    this.budget = 1500,
    this.reputation = 0.6,
  });

  String get firstName => name.split(' ').first;
}

class Activity {
  final String name;
  final String area;
  const Activity(this.name, this.area);
}

class Event {
  final String id;
  final String title;
  final EventCategory category;
  final Set<String> tags;
  final String venue;
  final Slot slot;
  final DateTime startsAt;
  final int price;
  final String description;
  final List<Activity> activities;
  final int capacity;

  /// Event that this one unlocks for people who complete it together.
  final String? followUpId;

  const Event({
    required this.id,
    required this.title,
    required this.category,
    required this.tags,
    required this.venue,
    required this.slot,
    required this.startsAt,
    required this.price,
    required this.description,
    this.activities = const [],
    this.capacity = 200,
    this.followUpId,
  });
}

/// A student's registration for an event.
class Attendance {
  final String studentId;
  final String eventId;

  /// Registered alone and open to company.
  final bool solo;
  final bool lookingForCompany;
  const Attendance(this.studentId, this.eventId, {this.solo = false, this.lookingForCompany = false});
}

/// One reason behind a score, written for people to read.
class Reason {
  final String text;
  final double weight;
  const Reason(this.text, this.weight);
  @override
  String toString() => text;
}
