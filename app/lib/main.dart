import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'data/live.dart';
import 'data/store.dart';
import 'screens/auth.dart';
import 'screens/shell.dart';

/// Built with SUPABASE_URL and SUPABASE_ANON_KEY the app is live: real
/// accounts, realtime squads and the Claude copilot. Without them it runs
/// the offline demo.
///
/// Offline, `?jump=squad|quest|end` opens the web build part-way through
/// the demo, for rehearsing or recovering a live demo.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Live? live;
  try {
    live = await Live.init();
  } catch (e) {
    debugPrint('live backend unavailable: $e');
  }
  if (live != null) {
    return runApp(AfterhoursApp(store: AppStore(live: live), home: AuthGate(live: live)));
  }

  final jump = Uri.base.queryParameters['jump'];
  if (jump == null) return runApp(const AfterhoursApp());
  final store = AppStore(simulate: false);
  await store.completeOnboarding(name: Seed.me.name, interests: Seed.me.interests, energy: Seed.me.energy);
  final fest = store.event(Seed.festivalId);
  store
    ..viewEvent(fest.id)
    ..viewPeople(fest.id);
  await store.joinSquad(store.proposeSquad(fest), fest);
  while (store.hasCelebration) {
    store.takeCelebration();
  }
  if (jump == 'quest' || jump == 'end') {
    await store.checkIn(store.squad!.meetupCode);
    store
      ..discoWith(store.newPeople.first.id)
      ..answerQuiz(1);
    await store.snapMural();
    store.recruit(store.recruitable.first.other.id);
  }
  if (jump == 'end') {
    for (final m in store.squad!.others(store.me.id)) {
      store.askToConnect(m.id);
    }
    store.stampPassport();
  }
  while (store.hasCelebration) {
    store.takeCelebration();
  }
  runApp(AfterhoursApp(store: store, home: const HomeShell()));
}
