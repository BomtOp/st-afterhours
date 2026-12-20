import 'package:afterhours/app.dart';
import 'package:afterhours/data/store.dart';
import 'package:afterhours/screens/swipe_discovery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('SwipeDiscoveryScreen saves, skips, and shows social matches on Interested', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(simulate: false);
    await tester.pumpWidget(AfterhoursApp(store: store, home: const SwipeDiscoveryScreen()));
    await tester.pumpAndSettle();

    // Save first event
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('★ Saved (1)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Express interest -> opens compatible attendees & squad sheet
    await tester.tap(find.text('Interested'));
    await tester.pumpAndSettle();
    expect(find.text('INTERESTED · SOCIAL MATCHES FOUND'), findsOneWidget);
    expect(find.text('COMPATIBLE ATTENDEES'), findsOneWidget);

    // Dismiss sheet and keep swiping
    await tester.ensureVisible(find.text('Keep swiping'));
    await tester.tap(find.text('Keep swiping'));
    await tester.pumpAndSettle();
    expect(find.text('Skip'), findsOneWidget);
  });
}
