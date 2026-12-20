import 'package:afterhours/app.dart';
import 'package:afterhours/data/store.dart';
import 'package:afterhours/screens/pixel_world.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('PixelWorldScreen lets students customize avatar, preview stalls, and bookmark', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(simulate: false);
    await tester.pumpWidget(AfterhoursApp(store: store, home: const PixelWorldScreen()));
    await tester.pumpAndSettle();

    // Venue & stalls render
    expect(find.text('Dough Bites Truck'), findsOneWidget);
    expect(find.text('★ 1 saved'), findsOneWidget);

    // Open avatar customizer
    await tester.tap(find.text('Avatar'));
    await tester.pumpAndSettle();
    expect(find.text('Random'), findsOneWidget);
    await tester.tap(find.byType(AhButton).last);
    await tester.pumpAndSettle();

    // Tap Dough Bites Truck stall to preview & bookmark
    await tester.tap(find.text('Dough Bites Truck'));
    await tester.pumpAndSettle();
    expect(find.text('Glazed Dough Bites (6pc)'), findsOneWidget);
    await tester.tap(find.text('Bookmark'));
    await tester.pumpAndSettle();
    expect(find.text('★ 2 saved'), findsOneWidget);
  });
}
