import 'package:afterhours/app.dart';
import 'package:afterhours/data/store.dart';
import 'package:afterhours/screens/time_capsule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('TimeCapsuleScreen switches Monthly/Yearly recaps and reconnects with people', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(simulate: false);
    await tester.pumpWidget(AfterhoursApp(store: store, home: const TimeCapsuleScreen()));
    await tester.pumpAndSettle();

    // Monthly recap default
    expect(find.text('DECEMBER RECAP'), findsOneWidget);
    expect(find.text('Neon Nights Fest'), findsOneWidget);
    expect(find.text('Rooftop Acoustic Open Mic'), findsNothing);

    // Switch to Yearly recap
    await tester.tap(find.text('2026 Yearly Recap'));
    await tester.pumpAndSettle();
    expect(find.text('2026 WRAPPED'), findsOneWidget);

    // Scroll down and tap to reconnect with Riya
    await tester.drag(find.text('2026 WRAPPED'), const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riya Sharma 👋').first);
    await tester.pumpAndSettle();
    expect(find.text('Riya Sharma · Sent ✓'), findsWidgets);
  });
}
