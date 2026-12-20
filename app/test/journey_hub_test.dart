import 'package:afterhours/app.dart';
import 'package:afterhours/data/store.dart';
import 'package:afterhours/screens/journey_hub.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('JourneyHubScreen renders Digital Twin, Smart Planner, Crowd Pulse, and Seasons', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(simulate: false);
    await tester.pumpWidget(AfterhoursApp(store: store, home: const JourneyHubScreen()));
    await tester.pumpAndSettle();

    // Digital Twin tab
    expect(find.text('YOUR SOCIAL TWIN'), findsOneWidget);
    expect(find.text('SQUAD STREAK'), findsOneWidget);

    // Smart Planner tab
    await tester.tap(find.text('Planner'));
    await tester.pumpAndSettle();
    expect(find.text('SMART NIGHT PLANNER'), findsOneWidget);

    // Crowd & Social Pulse tab
    await tester.tap(find.text('Pulse'));
    await tester.pumpAndSettle();
    expect(find.textContaining('attendees nearby'), findsOneWidget);

    // Seasonal Campaigns & Reputation tab
    await tester.drag(find.text('Pulse'), const Offset(-160, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seasons'));
    await tester.pumpAndSettle();
    expect(find.text('WINTER FEST SEASON'), findsOneWidget);
    expect(find.textContaining('Event Squad Streak'), findsOneWidget);
  });
}
