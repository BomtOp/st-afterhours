import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'data/store.dart';
import 'screens/shell.dart';

/// `?jump=squad|quest|end` opens the web build part-way through the demo,
/// for rehearsing or recovering a live demo.
void main() {
  final jump = Uri.base.queryParameters['jump'];
  if (jump == null) return runApp(const AfterhoursApp());
  final store = AppStore(simulate: false);
  store.completeOnboarding(name: Seed.me.name, interests: Seed.me.interests, energy: Seed.me.energy);
  final fest = store.event(Seed.festivalId);
  store
    ..viewEvent(fest.id)
    ..viewPeople(fest.id)
    ..joinSquad(store.engine.formSquad(store.me, fest), fest);
  while (store.hasCelebration) {
    store.takeCelebration();
  }
  if (jump == 'quest' || jump == 'end') {
    store
      ..checkIn()
      ..discoWith(store.newPeople.first.id)
      ..answerQuiz(1)
      ..snapMural()
      ..recruit(store.recruitable.first.other.id);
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
