import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:test/test.dart';

SocialEngine build() => SocialEngine(
      graph: Seed.buildGraph(),
      students: {for (final s in [Seed.me, ...Seed.students]) s.id: s},
      events: {for (final e in Seed.events) e.id: e},
      interests: {for (final i in Seed.interests) i.id: i},
      attendance: [...Seed.attendance],
    );

void main() {
  final m = build();
  final fest = m.events[Seed.festivalId]!;

  test('energy fit is symmetric and maximal on equal energies', () {
    for (final a in SocialEnergy.values) {
      expect(energyFit(a, a), 1);
      for (final b in SocialEnergy.values) {
        expect(energyFit(a, b), energyFit(b, a));
      }
    }
  });

  test('compatibility is bounded and explains itself', () {
    for (final s in Seed.students) {
      final c = m.compatibility(Seed.me, s, event: fest);
      expect(c.score, inInclusiveRange(0, 1));
    }
    final kabir = m.compatibility(Seed.me, m.students['kabir']!, event: fest);
    expect(kabir.reasons, isNotEmpty);
    expect(kabir.reasons.first.text, contains('love'));
  });

  test('graph path explains a friend-of-friend', () {
    final zoya = m.compatibility(Seed.me, m.students['zoya']!, event: fest);
    expect(zoya.reasons.map((r) => r.text), contains('You both know Riya'));
  });

  test('the festival is the top recommendation in the demo', () {
    final picks = m.recommendEvents(Seed.me, candidates: Seed.events.where((e) => e.id != Seed.followUpId));
    expect(picks.first.event.id, Seed.festivalId);
    expect(picks.first.soloMatches.length, greaterThanOrEqualTo(4));
  });

  test('find my people ranks the strong solo fits first', () {
    final top4 = m.findMyPeople(Seed.me, fest, soloOnly: true).take(4).map((c) => c.other.id).toSet();
    expect(top4, {'kabir', 'zoya', 'arjun', 'tara'});
  });

  test('squad formation picks a cohesive squad of 5 around me', () {
    final p = m.formSquad(Seed.me, fest);
    expect(p.members.first.id, Seed.meId);
    expect(p.members.length, 5);
    expect(p.members.map((s) => s.id), isNot(contains('sam')));
    expect(p.cohesion, greaterThan(0.5));
    expect(p.sharedInterests, isNotEmpty);
  });

  test('vibe prediction reads a music festival as high energy', () {
    expect(m.recommendEvents(Seed.me, candidates: [fest]).first.topVibe, Vibe.highEnergy);
    final mic = m.events['open_mic']!;
    final v = m.predictVibe(mic);
    expect(v[Vibe.chill]! > v[Vibe.competitive]!, isTrue);
  });

  test('icebreakers mention a shared interest and the event', () {
    final ib = m.icebreakers(Seed.me, m.students['kabir']!, event: fest);
    expect(ib.first.context, contains('Neon Nights Fest'));
    expect(ib.first.ask, endsWith('?'));
  });

  test('graph strengthens repeated edges instead of duplicating', () {
    final g = Seed.buildGraph();
    final n = g.edges.length;
    g.link(Seed.meId, 'riya', EdgeKind.connected);
    expect(g.edges.length, n);
    expect(g.edgeBetween(Seed.meId, 'riya')!.weight, greaterThan(1));
  });

  test('friends of friends surfaces people one hop out', () {
    final g = Seed.buildGraph();
    final fof = g.friendsOfFriends(Seed.meId).map((e) => e.$1);
    expect(fof, containsAll(['zoya', 'meera']));
  });

  test('quest progress is shared and completes once', () {
    final run = QuestRun(Seed.festivalQuest);
    var done = false;
    for (final (i, s) in Seed.festivalQuest.steps.indexed) {
      done = run.complete(s.id, i.isEven ? 'me' : 'kabir');
    }
    expect(done, isTrue);
    expect(run.finished, isTrue);
    expect(run.complete('gather', 'me'), isFalse);
  });

  test('level curve is monotonic', () {
    for (var l = 1; l < 10; l++) {
      expect(Levels.xpFor(l + 1), greaterThan(Levels.xpFor(l)));
      expect(Levels.levelOf(Levels.xpFor(l)), l);
    }
  });

  test('mutual waves are seated in the squad first', () {
    final w = Seed.world;
    final engine = SocialEngine(
      graph: w.buildGraph(),
      students: {for (final s in w.students) s.id: s},
      events: {for (final e in w.events) e.id: e},
      interests: {for (final i in w.interests) i.id: i},
      attendance: [...w.attendance],
    );
    final ev = engine.events[Seed.festivalId]!;
    final p = engine.formSquad(Seed.me, ev, keep: {'sam'});
    expect(p.members.map((m) => m.id), contains('sam'));
  });

  test('world rows round-trip', () {
    final e = Seed.events.first;
    final back = World.eventFromRow(World.eventToRow(e));
    expect(back.title, e.title);
    expect(back.activities.length, e.activities.length);
    expect(back.startsAt, e.startsAt);
    final s = World.studentFromRow(World.studentToRow(Seed.students.first));
    expect(s.interests, Seed.students.first.interests);
    final q = World.questFromRow(World.questToRow(Seed.festivalQuest));
    expect(q.steps.firstWhere((x) => x.id == 'quiz').answer, 1);
  });
}
