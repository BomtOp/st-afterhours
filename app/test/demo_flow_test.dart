import 'package:afterhours/app.dart';
import 'package:afterhours/data/store.dart';
import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Looping animations never settle, so pump fixed steps instead.
Future<void> settle(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tapText(WidgetTester t, String text) async {
  final f = find.text(text, skipOffstage: false);
  expect(f, findsWidgets, reason: 'no "$text" on screen');
  await t.ensureVisible(f.last);
  await t.pump();
  await t.tap(f.last, warnIfMissed: false);
  await settle(t);
}

void main() {
  testWidgets('the six-beat demo runs end to end', (t) async {
    t.view.physicalSize = const Size(430 * 3, 932 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final store = AppStore(simulate: false);
    await t.pumpWidget(AfterhoursApp(store: store));
    await settle(t);

    // 1. The problem.
    await tapText(t, 'START THE NIGHT');
    expect(find.textContaining('none of my friends'), findsOneWidget);
    await tapText(t, 'FIND MY NIGHT');
    expect(store.beatsDone, 1);

    // 2. Discovery: the festival is the top pick.
    expect(find.text('NEON NIGHTS FEST'), findsWidgets);
    await tapText(t, 'NEON NIGHTS FEST');
    expect(store.beatsDone, 2);

    // 3. Connection.
    await tapText(t, 'FIND MY PEOPLE');
    expect(store.beatsDone, 3);
    expect(store.engine.findMyPeople(store.me, store.event(Seed.festivalId), soloOnly: true), hasLength(7));

    // 4. Squad: the signature moment, then join.
    await tapText(t, 'SOLO TO SQUAD');
    await settle(t, 3000);
    await tapText(t, 'JOIN THE SQUAD');
    await settle(t, 2600);
    expect(store.squad, isNotNull);
    expect(store.squad!.members.length, 5);
    expect(store.beatsDone, 4);

    // 5. Adventure: walk the quest.
    expect(await store.checkIn('WRONG1'), isFalse);
    expect(await store.checkIn(store.squad!.meetupCode.toLowerCase()), isTrue);
    expect(store.allArrived, isTrue);
    store.discoWith(store.newPeople.first.id);
    expect(store.answerQuiz(0), isFalse);
    expect(store.answerQuiz(1), isTrue);
    await store.snapMural();
    store.recruit(store.recruitable.first.other.id);
    expect(store.quest!.finished, isTrue);
    expect(store.unlockedEvents, contains(Seed.followUpId));
    expect(store.progress.unlocked, containsAll(['solo_to_squad', 'quest_crew', 'first_timer']));
    await settle(t, 2600);

    // 6. Afterstory.
    for (final m in store.squad!.others(store.me.id)) {
      store.askToConnect(m.id);
    }
    expect(store.exchanges.values.where((e) => e == ExchangeState.mutual).length, 3);
    expect(store.exchanges['arjun'], ExchangeState.declined);
    store.stampPassport();
    expect(store.beatsDone, 6);
    expect(store.progress.stamps.single.collectible, 'Neon Nights holo ticket');

    // Copilot answers offline from the same data.
    await store.askCopilot('Where do we meet?');
    expect(store.copilotChat.last.text, contains(store.squad!.meetupPoint));

    // Organiser numbers come from what just happened.
    final stats = await store.organiserStats(Seed.festivalId);
    expect(stats.soloInSquads, 5); // me plus four solos
    expect(stats.questsFinished, 1);
    expect(stats.connections, 3);

    // Every tab renders the end state.
    await settle(t, 2600);
    for (final tab in ['Squad', 'Quests', 'Graph', 'Passport', 'Discover']) {
      await t.tap(find.text(tab).last);
      await settle(t, 1500);
      expect(t.takeException(), isNull, reason: "tab $tab");
    }
  });
}
