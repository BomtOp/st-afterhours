import 'dart:convert';

import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store.dart';

// ---------------------------------------------------------------------------
// 1 & 2. Offline Event & Group snapshots
// ---------------------------------------------------------------------------

class CachedEventSnapshot {
  final String id;
  final String title;
  final String category;
  final String venue;
  final DateTime startsAt;
  final int price;
  final String description;
  final List<String> activities;

  const CachedEventSnapshot({
    required this.id,
    required this.title,
    required this.category,
    required this.venue,
    required this.startsAt,
    required this.price,
    required this.description,
    required this.activities,
  });

  factory CachedEventSnapshot.fromEvent(Event e) => CachedEventSnapshot(
        id: e.id,
        title: e.title,
        category: e.category.name,
        venue: e.venue,
        startsAt: e.startsAt,
        price: e.price,
        description: e.description,
        activities: [for (final a in e.activities) '${a.name} (${a.area})'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'venue': venue,
        'startsAt': startsAt.toIso8601String(),
        'price': price,
        'description': description,
        'activities': activities,
      };

  factory CachedEventSnapshot.fromJson(Map<String, dynamic> j) => CachedEventSnapshot(
        id: j['id'] as String,
        title: j['title'] as String,
        category: j['category'] as String,
        venue: j['venue'] as String,
        startsAt: DateTime.tryParse(j['startsAt'] as String? ?? '') ?? DateTime.now(),
        price: (j['price'] as num?)?.toInt() ?? 0,
        description: j['description'] as String? ?? '',
        activities: [for (final a in (j['activities'] as List? ?? const [])) a.toString()],
      );
}

class CachedSquadSnapshot {
  final String id;
  final String name;
  final String eventId;
  final String eventTitle;
  final String meetupPoint;
  final String meetupCode;
  final DateTime meetupAt;
  final List<String> memberNames;
  final List<String> recentMessages;

  const CachedSquadSnapshot({
    required this.id,
    required this.name,
    required this.eventId,
    required this.eventTitle,
    required this.meetupPoint,
    required this.meetupCode,
    required this.meetupAt,
    required this.memberNames,
    required this.recentMessages,
  });

  factory CachedSquadSnapshot.fromSquad(Squad s) => CachedSquadSnapshot(
        id: s.id,
        name: s.name,
        eventId: s.event.id,
        eventTitle: s.event.title,
        meetupPoint: s.meetupPoint,
        meetupCode: s.meetupCode,
        meetupAt: s.meetupAt,
        memberNames: [for (final m in s.members) m.name],
        recentMessages: [for (final c in s.chat.take(20)) c.text],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'eventId': eventId,
        'eventTitle': eventTitle,
        'meetupPoint': meetupPoint,
        'meetupCode': meetupCode,
        'meetupAt': meetupAt.toIso8601String(),
        'memberNames': memberNames,
        'recentMessages': recentMessages,
      };

  factory CachedSquadSnapshot.fromJson(Map<String, dynamic> j) => CachedSquadSnapshot(
        id: j['id'] as String,
        name: j['name'] as String,
        eventId: j['eventId'] as String,
        eventTitle: j['eventTitle'] as String,
        meetupPoint: j['meetupPoint'] as String,
        meetupCode: j['meetupCode'] as String,
        meetupAt: DateTime.tryParse(j['meetupAt'] as String? ?? '') ?? DateTime.now(),
        memberNames: [for (final m in (j['memberNames'] as List? ?? const [])) m.toString()],
        recentMessages: [for (final c in (j['recentMessages'] as List? ?? const [])) c.toString()],
      );
}

// ---------------------------------------------------------------------------
// 3. Bluetooth Communication (Nearby Mesh)
// ---------------------------------------------------------------------------

class NearbyPeer {
  final String id;
  final String name;
  final int rssi; // e.g. -54 dBm
  final String distanceLabel;
  final bool inMySquad;
  const NearbyPeer({
    required this.id,
    required this.name,
    required this.rssi,
    required this.distanceLabel,
    this.inMySquad = true,
  });
}

class MeshMessage {
  final String from;
  final String text;
  final DateTime sentAt;
  final String transport; // 'BLE Mesh' | 'Local Wi-Fi'
  const MeshMessage({
    required this.from,
    required this.text,
    required this.sentAt,
    this.transport = 'BLE Mesh',
  });
}

// ---------------------------------------------------------------------------
// 4. Offline QR Check-in Pass
// ---------------------------------------------------------------------------

class OfflineEventPass {
  final String eventId;
  final String eventTitle;
  final String userId;
  final String userName;
  final String squadCode;
  final DateTime issuedAt;

  const OfflineEventPass({
    required this.eventId,
    required this.eventTitle,
    required this.userId,
    required this.userName,
    required this.squadCode,
    required this.issuedAt,
  });

  /// Deterministic lightweight checksum so organisers can verify passes offline.
  static String checksum(String eventId, String userId, String squadCode) {
    final raw = 'ST_AH_V1|$eventId|$userId|$squadCode';
    var hash = 0x811c9dc5;
    for (final unit in raw.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash.toRadixString(16).toUpperCase().padLeft(8, '0');
  }

  String get qrPayload =>
      'afterhours://pass/v1/$eventId/$userId/$squadCode/${checksum(eventId, userId, squadCode)}';

  static ({bool valid, String reason, String? eventId, String? userId, String? squadCode}) verify(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('afterhours://pass/v1/')) {
      return (valid: false, reason: 'Not an Afterhours offline pass.', eventId: null, userId: null, squadCode: null);
    }
    final parts = trimmed.substring('afterhours://pass/v1/'.length).split('/');
    if (parts.length != 4) {
      return (valid: false, reason: 'Malformed pass payload.', eventId: null, userId: null, squadCode: null);
    }
    final [eventId, userId, squadCode, sig] = parts;
    final expected = checksum(eventId, userId, squadCode);
    if (sig.toUpperCase() != expected) {
      return (valid: false, reason: 'Invalid pass signature.', eventId: eventId, userId: userId, squadCode: squadCode);
    }
    return (valid: true, reason: 'Verified offline pass', eventId: eventId, userId: userId, squadCode: squadCode);
  }
}

// ---------------------------------------------------------------------------
// 5 & 6. Offline Payments & Digital Wallet
// ---------------------------------------------------------------------------

enum WalletRail {
  upiLite('UPI Lite (Offline)', 500, 2000, 'NPCI offline-ready pinless rail · ₹500/txn, ₹2,000 cap'),
  campusWallet('Campus Prepaid Wallet', 1000, 5000, 'Approved campus NFC/QR voucher · ₹1,000/txn, ₹5,000 cap');

  final String label;
  final int maxPerTxn;
  final int maxBalance;
  final String complianceNote;
  const WalletRail(this.label, this.maxPerTxn, this.maxBalance, this.complianceNote);
}

class OfflineTransaction {
  final String id;
  final String merchant;
  final int amount;
  final WalletRail rail;
  final DateTime createdAt;
  final bool settled;

  const OfflineTransaction({
    required this.id,
    required this.merchant,
    required this.amount,
    required this.rail,
    required this.createdAt,
    this.settled = false,
  });

  OfflineTransaction markSettled() => OfflineTransaction(
        id: id,
        merchant: merchant,
        amount: amount,
        rail: rail,
        createdAt: createdAt,
        settled: true,
      );
}

// ---------------------------------------------------------------------------
// 7 & 8. Preloaded Notifications & Local Event Updates
// ---------------------------------------------------------------------------

class PreloadedReminder {
  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final bool important;
  bool dismissed;

  PreloadedReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    this.important = false,
    this.dismissed = false,
  });
}

class LocalEventUpdate {
  final String id;
  final String eventId;
  final String title;
  final String body;
  final String channel; // 'Local Wi-Fi' | 'BLE Beacon'
  final DateTime broadcastAt;
  final bool synced;

  const LocalEventUpdate({
    required this.id,
    required this.eventId,
    required this.title,
    required this.body,
    required this.channel,
    required this.broadcastAt,
    this.synced = false,
  });

  LocalEventUpdate markSynced() => LocalEventUpdate(
        id: id,
        eventId: eventId,
        title: title,
        body: body,
        channel: channel,
        broadcastAt: broadcastAt,
        synced: true,
      );
}

// ---------------------------------------------------------------------------
// 9. Automatic Synchronization Queue
// ---------------------------------------------------------------------------

class SyncQueueItem {
  final String id;
  final String kind; // 'checkin' | 'message' | 'update' | 'payment'
  final String summary;
  final DateTime queuedAt;
  const SyncQueueItem({
    required this.id,
    required this.kind,
    required this.summary,
    required this.queuedAt,
  });
}

// ---------------------------------------------------------------------------
// 10. Emergency Communication
// ---------------------------------------------------------------------------

class EmergencyContact {
  final String role;
  final String phone;
  final String note;
  const EmergencyContact(this.role, this.phone, this.note);
}

class SafetyZone {
  final String name;
  final String kind; // 'exit' | 'medical' | 'security' | 'assembly' | 'stage'
  final double x; // 0..1 on schematic map
  final double y; // 0..1 on schematic map
  const SafetyZone(this.name, this.kind, this.x, this.y);
}

// ---------------------------------------------------------------------------
// Unified OfflineHub Controller
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Live backend: when attached, every hub action is written to the server
// (immediately when online, from the sync queue once back online).
// ---------------------------------------------------------------------------

class HubSnapshot {
  final List<Map<String, dynamic>> mesh, announcements, wallet;
  final int xp;
  const HubSnapshot({required this.mesh, required this.announcements, required this.wallet, required this.xp});
}

abstract class HubBackend {
  String get myId;
  Future<HubSnapshot> loadHub(String eventId);
  Future<void> sendMesh(String eventId, String senderName, String text);
  Future<void> announce(String eventId, String title, String body, String channel);
  Future<void> scanPass(String userId, String eventId, String squadCode);
  Future<void> walletTxn({required String kind, String rail = '', String merchant = '', int amount = 0, int coins = 0});
  void listenHub(String eventId,
      {required void Function(Map<String, dynamic>) onMesh, required void Function(Map<String, dynamic>) onAnnouncement});
}

class OfflineHub extends ChangeNotifier {
  static const _eventsKey = 'ah_offline_events_v1';
  static const _squadKey = 'ah_offline_squad_v1';

  // Live backend
  HubBackend? _backend;
  String? _liveEventId;
  final Map<String, Future<void> Function()> _pendingOps = {};
  bool get isLive => _backend != null;

  // Connectivity & Sync
  bool _isOnline = true;
  DateTime? _lastSyncedAt;
  final List<SyncQueueItem> _syncQueue = [];

  // 1 & 2: Cached events & squad
  List<CachedEventSnapshot> _cachedEvents = [];
  CachedSquadSnapshot? _cachedSquad;

  // 3: Bluetooth Mesh
  bool _bleActive = false;
  final List<NearbyPeer> _nearbyPeers = [];
  final List<MeshMessage> _meshMessages = [];

  // 4: Offline verified check-ins (organiser side)
  final List<String> _verifiedPasses = [];

  // 5 & 6: Offline Wallet + st. Coins
  WalletRail _activeRail = WalletRail.upiLite;
  int _walletBalance = 850;
  int _stCoins = 250;
  final List<String> _redeemedPerks = [];
  final List<OfflineTransaction> _transactions = [];

  // 7: Preloaded Notifications
  final List<PreloadedReminder> _reminders = [
    PreloadedReminder(
      id: 'rem_gate',
      title: 'Gates open at Main Lawn',
      body: 'Show your Offline QR Pass at Gate 2 for zero-signal entry.',
      timeLabel: '18:30',
      important: true,
    ),
    PreloadedReminder(
      id: 'rem_meetup',
      title: 'Squad Meetup Reminder',
      body: 'Meet your squad at the Fairy Lights Arch 15 mins before the opener.',
      timeLabel: '19:15',
      important: true,
    ),
    PreloadedReminder(
      id: 'rem_quest',
      title: 'Collaborative Quest Window',
      body: 'Complete 5 steps with your squad before 22:30 to unlock the afterparty.',
      timeLabel: '20:00',
    ),
    PreloadedReminder(
      id: 'rem_shuttle',
      title: 'Last Campus Shuttle',
      body: 'Free hostel shuttles depart from North Gate every 15 mins until 23:30.',
      timeLabel: '23:00',
    ),
  ];

  // 8: Local Event Updates
  final List<LocalEventUpdate> _localUpdates = [
    LocalEventUpdate(
      id: 'upd_1',
      eventId: Seed.festivalId,
      title: 'Indie Stage soundcheck live',
      body: 'Main stage starts in 15 mins. Water refill stations open near Food Court.',
      channel: 'Local Wi-Fi',
      broadcastAt: DateTime.now().subtract(const Duration(minutes: 12)),
      synced: true,
    ),
  ];

  // 10: Preloaded Emergency Data
  final List<EmergencyContact> emergencyContacts = const [
    EmergencyContact('Campus Security (24×7)', '+91 80 2293 2400', 'Main Gate & Patrol Desk'),
    EmergencyContact('Event Medical Tent', '+91 80 2293 2411', 'First-aid & ambulance near East Lawn'),
    EmergencyContact('St. AFTERHOURS Safety Lead', '+91 98450 01122', 'Festival Control Room'),
    EmergencyContact('National Emergency', '112', 'Police / Ambulance / Fire'),
    EmergencyContact('Women Helpline', '1091', '24×7 emergency support'),
  ];

  final List<SafetyZone> venueSafetyZones = const [
    SafetyZone('North Exit', 'exit', 0.50, 0.10),
    SafetyZone('East Exit', 'exit', 0.90, 0.52),
    SafetyZone('Main Gate Exit', 'exit', 0.50, 0.90),
    SafetyZone('Medical Tent', 'medical', 0.80, 0.28),
    SafetyZone('Security Desk', 'security', 0.22, 0.78),
    SafetyZone('Assembly Point', 'assembly', 0.20, 0.26),
    SafetyZone('Main Stage', 'stage', 0.50, 0.48),
  ];

  final List<String> safetyInstructions = const [
    'Keep your Offline QR Pass and squad meetup point saved before entering high-crowd zones.',
    'Always meet new squadmates in well-lit public areas (Fairy Lights Arch, Food Court, Main Stage).',
    'If signal drops, switch on BLE Mesh in Squad or Offline Hub to ping nearby squadmates.',
    'In any medical or crowd emergency, head to the nearest green Exit or the Medical Tent (East Lawn).',
    'Never share personal phone numbers or leave the venue with someone you just met.',
  ];

  // Getters
  bool get isOnline => _isOnline;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  List<SyncQueueItem> get syncQueue => List.unmodifiable(_syncQueue);
  int get pendingSyncCount => _syncQueue.length;
  List<CachedEventSnapshot> get cachedEvents => List.unmodifiable(_cachedEvents);
  CachedSquadSnapshot? get cachedSquad => _cachedSquad;
  bool get bleActive => _bleActive;
  List<NearbyPeer> get nearbyPeers => List.unmodifiable(_nearbyPeers);
  List<MeshMessage> get meshMessages => List.unmodifiable(_meshMessages);
  List<String> get verifiedPasses => List.unmodifiable(_verifiedPasses);
  WalletRail get activeRail => _activeRail;
  int get walletBalance => _walletBalance;
  int get stCoins => _stCoins;
  List<String> get redeemedPerks => List.unmodifiable(_redeemedPerks);
  List<OfflineTransaction> get transactions => List.unmodifiable(_transactions);
  List<PreloadedReminder> get reminders => List.unmodifiable(_reminders.where((r) => !r.dismissed));
  List<LocalEventUpdate> get localUpdates => List.unmodifiable(_localUpdates);

  /// Connects the hub to the live backend for one event: loads the real
  /// wallet ledger, st. Coins, nearby chat and broadcasts, and listens for more.
  void detach() {
    _backend = null;
    _liveEventId = null;
    _pendingOps.clear();
  }

  Future<void> attach(HubBackend backend, String eventId) async {
    if (_backend == backend && _liveEventId == eventId) return;
    _backend = backend;
    _liveEventId = eventId;
    try {
      final snap = await backend.loadHub(eventId);
      _applyWallet(snap.wallet, snap.xp);
      _meshMessages
        ..clear()
        ..addAll([for (final r in snap.mesh) _meshFrom(r)]);
      _localUpdates
        ..removeWhere((u) => u.synced && !u.id.startsWith('upd_'))
        ..insertAll(0, [for (final r in snap.announcements.reversed) _updateFrom(r)]);
      backend.listenHub(eventId, onMesh: (r) {
        if (r['sender_id'] == backend.myId) return;
        _meshMessages.add(_meshFrom(r));
        notifyListeners();
      }, onAnnouncement: (r) {
        if (_localUpdates.any((u) => u.id == r['id'])) return;
        if (r['author_id'] == backend.myId) return;
        _localUpdates.insert(0, _updateFrom(r));
        notifyListeners();
      });
    } catch (e) {
      debugPrint('OfflineHub attach failed: $e');
    }
    notifyListeners();
  }

  void _applyWallet(List<Map<String, dynamic>> rows, int xp) {
    var balance = 850, coins = 250 + xp ~/ 5;
    _transactions.clear();
    _redeemedPerks.clear();
    for (final r in rows) {
      final amount = (r['amount'] as num?)?.toInt() ?? 0;
      final c = (r['coins'] as num?)?.toInt() ?? 0;
      balance += amount;
      coins += c;
      final kind = r['kind'] as String? ?? '';
      if (kind == 'pay') {
        _transactions.insert(
            0,
            OfflineTransaction(
              id: 'TXN-${(r['id'] as String? ?? '').split('-').first.toUpperCase()}',
              merchant: r['merchant'] as String? ?? '',
              amount: -amount,
              rail: WalletRail.values.where((w) => w.name == r['rail']).firstOrNull ?? WalletRail.upiLite,
              createdAt: DateTime.tryParse(r['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
              settled: true,
            ));
      } else if (kind == 'redeem') {
        _redeemedPerks.insert(0, '${r['merchant']} ($c st. Coins)');
      }
    }
    _walletBalance = balance;
    _stCoins = coins < 0 ? 0 : coins;
  }

  static MeshMessage _meshFrom(Map<String, dynamic> r) => MeshMessage(
        from: r['sender_name'] as String? ?? 'Someone nearby',
        text: r['text'] as String? ?? '',
        sentAt: DateTime.tryParse(r['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      );

  static LocalEventUpdate _updateFrom(Map<String, dynamic> r) => LocalEventUpdate(
        id: r['id'] as String,
        eventId: r['event_id'] as String,
        title: r['title'] as String? ?? '',
        body: r['body'] as String? ?? '',
        channel: r['channel'] as String? ?? 'Local Wi-Fi',
        broadcastAt: DateTime.tryParse(r['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        synced: true,
      );

  /// Runs a server write now when online, or queues it for the next sync.
  void _push(String kind, String summary, Future<void> Function()? op) {
    if (!_isOnline) {
      final id = _enqueue(kind, summary);
      if (op != null) _pendingOps[id] = op;
      return;
    }
    if (op == null) return;
    op().catchError((Object e) {
      debugPrint('OfflineHub write failed, queued: $e');
      _pendingOps[_enqueue(kind, summary)] = op;
      notifyListeners();
    });
  }

  /// Load cached events & squad from local storage on startup.
  Future<void> hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final evRaw = prefs.getString(_eventsKey);
      if (evRaw != null) {
        final list = jsonDecode(evRaw) as List;
        _cachedEvents = [for (final item in list) CachedEventSnapshot.fromJson(item as Map<String, dynamic>)];
      }
      final sqRaw = prefs.getString(_squadKey);
      if (sqRaw != null) {
        _cachedSquad = CachedSquadSnapshot.fromJson(jsonDecode(sqRaw) as Map<String, dynamic>);
      }
      notifyListeners();
    } catch (_) {
      // Storage unavailable in restricted environments; in-memory state still works.
    }
  }

  /// 1. Cache all loaded events locally for offline access.
  Future<void> cacheEvents(Iterable<Event> events) async {
    _cachedEvents = [for (final e in events) CachedEventSnapshot.fromEvent(e)];
    _lastSyncedAt ??= DateTime.now();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_eventsKey, jsonEncode([for (final e in _cachedEvents) e.toJson()]));
    } catch (_) {}
  }

  /// 2. Cache squad details and meetup arrangements locally.
  Future<void> cacheSquad(Squad? squad) async {
    _cachedSquad = squad == null ? null : CachedSquadSnapshot.fromSquad(squad);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_cachedSquad == null) {
        await prefs.remove(_squadKey);
      } else {
        await prefs.setString(_squadKey, jsonEncode(_cachedSquad!.toJson()));
      }
    } catch (_) {}
  }

  /// 3. Toggle Bluetooth LE nearby mesh scanning & messaging.
  void toggleBluetoothMesh({Squad? squad}) {
    _bleActive = !_bleActive;
    _nearbyPeers.clear();
    if (_bleActive) {
      final names = squad != null
          ? [for (final m in squad.members) m.name]
          : const ['Riya Sharma', 'Kabir Nair', 'Ananya Iyer'];
      final rssis = [-52, -64, -73, -81];
      final distances = ['~4 m', '~11 m', '~22 m', '~35 m'];
      for (var i = 0; i < names.length && i < 4; i++) {
        _nearbyPeers.add(NearbyPeer(
          id: 'ble_$i',
          name: names[i],
          rssi: rssis[i],
          distanceLabel: distances[i],
        ));
      }
      if (_meshMessages.isEmpty) {
        _meshMessages.add(MeshMessage(
          from: names.first,
          text: 'Signal is weak near the stage — I\'m by the Fairy Lights Arch!',
          sentAt: DateTime.now().subtract(const Duration(minutes: 2)),
        ));
      }
    }
    notifyListeners();
  }

  void sendMeshMessage(String senderName, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _meshMessages.add(MeshMessage(from: senderName, text: trimmed, sentAt: DateTime.now()));
    final b = _backend, ev = _liveEventId;
    if (b != null && ev != null) {
      _push('message', 'BLE mesh msg: "$trimmed"', () => b.sendMesh(ev, senderName, trimmed));
    } else if (!_isOnline) {
      _enqueue('message', 'BLE mesh msg: "$trimmed"');
    }
    notifyListeners();
  }

  /// 4. Generate & verify Offline QR Passes.
  OfflineEventPass buildPass({required Event event, required Student me, Squad? squad}) => OfflineEventPass(
        eventId: event.id,
        eventTitle: event.title,
        userId: me.id,
        userName: me.name,
        squadCode: squad?.meetupCode ?? 'SOLO01',
        issuedAt: DateTime.now(),
      );

  ({bool valid, String reason}) verifyAndRecordPass(String raw) {
    final res = OfflineEventPass.verify(raw);
    if (res.valid) {
      final entry = '${res.userId} · ${res.eventId} (${res.squadCode})';
      if (!_verifiedPasses.contains(entry)) {
        _verifiedPasses.insert(0, entry);
        final b = _backend;
        if (b != null) {
          _push('checkin', 'Offline QR check-in: $entry', () => b.scanPass(res.userId!, res.eventId!, res.squadCode ?? ''));
        } else if (!_isOnline) {
          _enqueue('checkin', 'Offline QR check-in: $entry');
        }
        notifyListeners();
      }
    }
    return (valid: res.valid, reason: res.reason);
  }

  /// 5 & 6. Offline Payments & Digital Wallet.
  void selectWalletRail(WalletRail rail) {
    _activeRail = rail;
    notifyListeners();
  }

  String? topUpWallet(int amount) {
    if (!_isOnline) return 'Top-up requires internet connectivity.';
    if (amount <= 0) return 'Enter a valid amount.';
    if (_walletBalance + amount > _activeRail.maxBalance) {
      return 'Exceeds ${_activeRail.label} limit of ₹${_activeRail.maxBalance}.';
    }
    _walletBalance += amount;
    final b = _backend;
    if (b != null) _push('payment', 'Top-up ₹$amount', () => b.walletTxn(kind: 'topup', rail: _activeRail.name, amount: amount));
    notifyListeners();
    return null;
  }

  String? payOffline({required String merchant, required int amount}) {
    if (amount <= 0) return 'Enter a valid amount.';
    if (amount > _activeRail.maxPerTxn) {
      return 'Offline limit for ${_activeRail.label} is ₹${_activeRail.maxPerTxn} per transaction.';
    }
    if (amount > _walletBalance) {
      return 'Insufficient offline wallet balance (₹$_walletBalance available).';
    }
    _walletBalance -= amount;
    final txn = OfflineTransaction(
      id: 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      merchant: merchant,
      amount: amount,
      rail: _activeRail,
      createdAt: DateTime.now(),
      settled: _isOnline,
    );
    _transactions.insert(0, txn);
    final b = _backend, rail = _activeRail.name;
    if (b != null) {
      _push('payment', 'Settle ₹$amount at $merchant (${_activeRail.label})',
          () => b.walletTxn(kind: 'pay', rail: rail, merchant: merchant, amount: -amount));
    } else if (!_isOnline) {
      _enqueue('payment', 'Settle ₹$amount at $merchant (${_activeRail.label})');
    }
    notifyListeners();
    return null;
  }

  /// Student Tribe st. Coins redemption for brand & fest perks.
  String? redeemStCoins({required String perkTitle, required int cost}) {
    if (cost > _stCoins) return 'Need $cost st. Coins ($_stCoins available).';
    _stCoins -= cost;
    _redeemedPerks.insert(0, '$perkTitle (-$cost st. Coins)');
    final b = _backend;
    if (b != null) _push('payment', 'Redeem $perkTitle', () => b.walletTxn(kind: 'redeem', merchant: perkTitle, coins: -cost));
    notifyListeners();
    return null;
  }

  /// 1-Tap Squad UPI Bill Split.
  String splitSquadBill({required String label, required int totalAmount, required int members}) {
    final count = members < 2 ? 2 : members;
    final share = (totalAmount / count).ceil();
    final summary = 'UPI Split: $label · ₹$share/person ($count people)';
    final b = _backend;
    if (b != null) {
      _push('payment', summary, () => b.walletTxn(kind: 'split', merchant: label, amount: 0, coins: 0));
    } else if (!_isOnline) {
      _enqueue('payment', summary);
    }
    notifyListeners();
    return 'Split ₹$totalAmount across $count squadmates → ₹$share each via UPI!';
  }

  /// 7. Dismiss a preloaded notification.
  void dismissReminder(String id) {
    for (final r in _reminders) {
      if (r.id == id) r.dismissed = true;
    }
    notifyListeners();
  }

  /// 8. Organiser local broadcast over Wi-Fi / BLE.
  void broadcastLocalUpdate({
    required String eventId,
    required String title,
    required String body,
    String channel = 'Local Wi-Fi',
  }) {
    if (title.trim().isEmpty || body.trim().isEmpty) return;
    final update = LocalEventUpdate(
      id: 'upd_${DateTime.now().millisecondsSinceEpoch}',
      eventId: eventId,
      title: title.trim(),
      body: body.trim(),
      channel: channel,
      broadcastAt: DateTime.now(),
      synced: _isOnline,
    );
    _localUpdates.insert(0, update);
    final b = _backend;
    if (b != null) {
      _push('update', 'Local broadcast: ${update.title}', () => b.announce(eventId, update.title, update.body, channel));
    } else if (!_isOnline) {
      _enqueue('update', 'Local broadcast: ${update.title}');
    }
    notifyListeners();
  }

  /// 9. Connectivity toggle & Automatic Synchronization.
  void setOnline(bool online) {
    if (_isOnline == online) return;
    _isOnline = online;
    if (_isOnline) {
      syncNow();
    } else {
      notifyListeners();
    }
  }

  String _enqueue(String kind, String summary) {
    final id = 'sq_${DateTime.now().microsecondsSinceEpoch}';
    _syncQueue.add(SyncQueueItem(
      id: id,
      kind: kind,
      summary: summary,
      queuedAt: DateTime.now(),
    ));
    return id;
  }

  int syncNow() {
    final count = _syncQueue.length;
    final ops = [for (final q in _syncQueue) _pendingOps.remove(q.id)].whereType<Future<void> Function()>().toList();
    _syncQueue.clear();
    // Flush queued writes to the server in order; a failure re-queues it.
    () async {
      for (final op in ops) {
        try {
          await op();
        } catch (e) {
          debugPrint('Sync write failed, re-queued: $e');
          _pendingOps[_enqueue('retry', 'Retry queued write')] = op;
          notifyListeners();
        }
      }
    }();
    for (var i = 0; i < _transactions.length; i++) {
      if (!_transactions[i].settled) _transactions[i] = _transactions[i].markSettled();
    }
    for (var i = 0; i < _localUpdates.length; i++) {
      if (!_localUpdates[i].synced) _localUpdates[i] = _localUpdates[i].markSynced();
    }
    _lastSyncedAt = DateTime.now();
    notifyListeners();
    return count;
  }
}
