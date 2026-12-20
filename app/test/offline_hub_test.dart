import 'package:afterhours/data/offline_hub.dart';
import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('OfflineHub covers all 10 offline capabilities end-to-end', () async {
    SharedPreferences.setMockInitialValues({});
    final hub = OfflineHub();
    final world = Seed.world;

    // 1. Offline Event Access
    await hub.cacheEvents(world.events);
    expect(hub.cachedEvents.length, world.events.length);

    // 4. Offline QR Check-in + Organiser Verification
    final fest = world.events.first;
    final pass = hub.buildPass(event: fest, me: Seed.me);
    hub.setOnline(false);
    final verified = hub.verifyAndRecordPass(pass.qrPayload);
    expect(verified.valid, isTrue);
    expect(hub.verifiedPasses.length, 1);

    // Tampered pass rejected
    final bad = hub.verifyAndRecordPass('${pass.qrPayload}X');
    expect(bad.valid, isFalse);

    // 3. Bluetooth Communication (Nearby Mesh)
    hub.toggleBluetoothMesh();
    expect(hub.bleActive, isTrue);
    expect(hub.nearbyPeers, isNotEmpty);
    hub.sendMeshMessage('Maya', 'By the Fairy Lights Arch!');
    expect(hub.meshMessages.last.text, 'By the Fairy Lights Arch!');

    // 5 & 6. Offline Payments & Digital Wallet limits
    expect(hub.payOffline(merchant: 'Food Stall', amount: 600), isNotNull); // > ₹500 UPI Lite cap
    expect(hub.payOffline(merchant: 'Food Stall', amount: 250), isNull);
    expect(hub.walletBalance, 600);
    expect(hub.transactions.first.settled, isFalse);

    // 7. Preloaded Notifications
    final initialReminders = hub.reminders.length;
    expect(initialReminders, greaterThan(0));
    hub.dismissReminder(hub.reminders.first.id);
    expect(hub.reminders.length, initialReminders - 1);

    // 8. Local Event Updates
    hub.broadcastLocalUpdate(
      eventId: fest.id,
      title: 'Gate 2 Open',
      body: 'Fast-track entry for squads.',
      channel: 'BLE Beacon',
    );
    expect(hub.localUpdates.first.title, 'Gate 2 Open');

    // 9. Automatic Synchronization on reconnect
    expect(hub.pendingSyncCount, greaterThanOrEqualTo(4));
    hub.setOnline(true);
    expect(hub.pendingSyncCount, 0);
    expect(hub.transactions.first.settled, isTrue);
    expect(hub.localUpdates.first.synced, isTrue);

    // 10. Emergency Communication
    expect(hub.emergencyContacts, isNotEmpty);
    expect(hub.venueSafetyZones, isNotEmpty);
    expect(hub.safetyInstructions, isNotEmpty);
  });
}
