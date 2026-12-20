import 'dart:async';
import 'dart:typed_data';

import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'offline_hub.dart';

/// Build-time backend config. Without it the app runs the offline demo.
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
abstract final class LiveConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get enabled => url.isNotEmpty && anonKey.isNotEmpty;
}

/// Thin layer over Supabase: auth, tables, realtime, storage and the Claude
/// copilot function. The store owns the state; this only moves data.
class Live implements HubBackend {
  Live._();
  static Live? _instance;

  static Future<Live?> init() async {
    if (!LiveConfig.enabled) return null;
    if (_instance != null) return _instance;
    await Supabase.initialize(url: LiveConfig.url, anonKey: LiveConfig.anonKey);
    return _instance = Live._();
  }

  SupabaseClient get db => Supabase.instance.client;
  String? get uid => db.auth.currentUser?.id;
  Stream<AuthState> get authChanges => db.auth.onAuthStateChange;

  final List<RealtimeChannel> _channels = [];

  // ------------------------------------------------------------ auth

  Future<void> signUp(String email, String password) async {
    final r = await db.auth.signUp(email: email.trim(), password: password);
    if (r.session == null) {
      // Email confirmation is on for this project: try signing in anyway so
      // the error message explains what to do.
      await db.auth.signInWithPassword(email: email.trim(), password: password);
    }
  }

  Future<void> signIn(String email, String password) =>
      db.auth.signInWithPassword(email: email.trim(), password: password);

  /// Instant live account with zero emails sent (requires Anonymous Sign-Ins enabled in Supabase).
  Future<void> signInAsGuest() => db.auth.signInAnonymously();

  Future<void> signOut() async {
    await unsubscribeAll();
    await db.auth.signOut();
  }

  // ------------------------------------------------------------ world

  Future<Student?> myProfile() async {
    final id = uid;
    if (id == null) return null;
    final r = await db.from('profiles').select().eq('id', id).maybeSingle();
    return r == null ? null : World.studentFromRow(r);
  }

  Future<void> saveProfile(Student s, {required String handle}) async {
    await db.from('profiles').upsert({...World.studentToRow(s), 'is_demo': false});
    await db.from('contacts').upsert({'user_id': s.id, 'handle': handle});
  }

  Future<String?> myHandle() async {
    final r = await db.from('contacts').select('handle').eq('user_id', uid!).maybeSingle();
    return r?['handle'] as String?;
  }

  /// Everything the engine reasons over, fetched fresh.
  Future<World> loadWorld() async {
    final results = await Future.wait([
      db.from('profiles').select(),
      db.from('events').select(),
      db.from('attendance').select(),
      db.from('graph_nodes').select(),
      db.from('ties').select(),
      db.from('quests').select(),
      db.rpc('social_edges'),
    ]);
    final profiles = results[0] as List;
    final events = results[1] as List;
    final edges = (results[6] as List)
        .map((r) => Tie((r as Map)['a'] as String, r['b'] as String, EdgeKind.connected));
    return World(
      students: [for (final r in profiles) World.studentFromRow(r as Map<String, dynamic>)],
      events: [for (final r in events) World.eventFromRow(r as Map<String, dynamic>)],
      attendance: [for (final r in results[2] as List) World.attendanceFromRow(r as Map<String, dynamic>)],
      interests: Seed.interests,
      extraNodes: [for (final r in results[3] as List) World.nodeFromRow(r as Map<String, dynamic>)],
      ties: [
        for (final r in results[4] as List) World.tieFromRow(r as Map<String, dynamic>),
        ...edges,
      ],
      quests: [for (final r in results[5] as List) World.questFromRow(r as Map<String, dynamic>)],
      lockedEvents: {
        for (final r in events)
          if ((r as Map)['locked'] == true) r['id'] as String
      },
    );
  }

  Future<void> addTie(String b, EdgeKind kind) =>
      db.from('ties').upsert({'a': uid, 'b': b, 'kind': kind.name}, ignoreDuplicates: true);

  Future<void> register(String eventId) => db.from('attendance').upsert(
      {'user_id': uid, 'event_id': eventId, 'solo': true, 'looking': true},
      ignoreDuplicates: true);

  // ------------------------------------------------------------ waves

  Future<void> wave(String to, String eventId) =>
      db.from('waves').upsert({'from_id': uid, 'to_id': to, 'event_id': eventId}, ignoreDuplicates: true);

  /// My waves, and returned waves (visible only once I've waved too).
  Future<(Set<String> sent, Set<String> back)> waves(String eventId) async {
    final rows = await db.from('waves').select().eq('event_id', eventId);
    final sent = <String>{}, back = <String>{};
    for (final r in rows) {
      if (r['from_id'] == uid) sent.add(r['to_id'] as String);
      if (r['to_id'] == uid) back.add(r['from_id'] as String);
    }
    return (sent, back);
  }

  /// How many people waved at me without my waving back. Never who.
  Future<int> incomingWaves(String eventId) async => (await db.rpc('incoming_waves', params: {'ev': eventId})) as int;

  // ------------------------------------------------------------ squads

  /// Real (non-demo) members per squad, so two phones always converge on the
  /// squad that already has real people in it.
  Future<Map<String, ({int real, int total})>> _squadSizes(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await db.from('squad_members').select('squad_id, profiles!inner(is_demo)').inFilter('squad_id', ids);
    final out = <String, ({int real, int total})>{};
    for (final r in rows) {
      final id = r['squad_id'] as String;
      final demo = (r['profiles'] as Map?)?['is_demo'] == true;
      final c = out[id] ?? (real: 0, total: 0);
      out[id] = (real: c.real + (demo ? 0 : 1), total: c.total + 1);
    }
    return out;
  }

  List<Map<String, dynamic>> _rank(List<Map<String, dynamic>> squads, Map<String, ({int real, int total})> sizes) {
    squads.sort((a, b) {
      final ra = sizes[a['id']]?.real ?? 0, rb = sizes[b['id']]?.real ?? 0;
      if (ra != rb) return rb.compareTo(ra);
      return (b['created_at'] as String? ?? '').compareTo(a['created_at'] as String? ?? '');
    });
    return squads;
  }

  /// My squad at this event; if I'm in several, the one with the most real people.
  Future<Map<String, dynamic>?> mySquadFor(String? eventId) async {
    var q = db.from('squad_members').select('squad_id, squads!inner(*)').eq('user_id', uid!);
    if (eventId != null) q = q.eq('squads.event_id', eventId);
    final rows = await q;
    if (rows.isEmpty) return null;
    final squads = [for (final r in rows) Map<String, dynamic>.from(r['squads'] as Map)];
    return _rank(squads, await _squadSizes([for (final s in squads) s['id'] as String])).first;
  }

  Future<Map<String, dynamic>?> squadById(String id) => db.from('squads').select().eq('id', id).maybeSingle();

  /// Joins the open squad (< 6 members) at this event that already has the most
  /// real people, so two phones joining the same event land in the same squad.
  Future<Map<String, dynamic>?> findOpenSquad(String eventId) async {
    final squads = List<Map<String, dynamic>>.from(
      await db.from('squads').select().eq('event_id', eventId).order('created_at', ascending: false).limit(20),
    );
    final sizes = await _squadSizes([for (final s in squads) s['id'] as String]);
    for (final s in _rank(squads, sizes)) {
      if ((sizes[s['id']]?.total ?? 0) < 6) {
        await db.from('squad_members').upsert({'squad_id': s['id'], 'user_id': uid}, ignoreDuplicates: true);
        return s;
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> createSquad({
    required String eventId,
    required String name,
    required double cohesion,
    required List<String> shared,
    required List<String> memberIds,
    required String meetupPoint,
  }) async {
    final squad = await db
        .from('squads')
        .insert({
          'event_id': eventId,
          'name': name,
          'cohesion': cohesion,
          'shared': shared,
          'meetup_point': meetupPoint,
          'created_by': uid,
        })
        .select()
        .single();
    // Me first: the policy lets members add the rest.
    await db.from('squad_members').insert({'squad_id': squad['id'], 'user_id': uid});
    final rest = memberIds.where((m) => m != uid).toList();
    if (rest.isNotEmpty) {
      await db.from('squad_members').insert([
        for (final m in rest) {'squad_id': squad['id'], 'user_id': m}
      ]);
    }
    return squad;
  }

  Future<List<Map<String, dynamic>>> members(String squadId) async =>
      List<Map<String, dynamic>>.from(await db.from('squad_members').select().eq('squad_id', squadId));

  Future<List<Map<String, dynamic>>> messages(String squadId) async => List<Map<String, dynamic>>.from(
      await db.from('messages').select().eq('squad_id', squadId).order('created_at').limit(200));

  Future<void> send(String squadId, String text) =>
      db.from('messages').insert({'squad_id': squadId, 'sender_id': uid, 'kind': 'user', 'text': text});

  Future<void> setSharing(String squadId, bool on) =>
      db.from('squad_members').update({'sharing_location': on}).eq('squad_id', squadId).eq('user_id', uid!);

  /// QR check-in: the server checks the code against the squad's.
  Future<bool> checkIn(String squadId, String code) async =>
      (await db.rpc('check_in', params: {'s': squadId, 'code': code})) as bool;

  Future<List<Map<String, dynamic>>> progress(String squadId) async =>
      List<Map<String, dynamic>>.from(await db.from('quest_progress').select().eq('squad_id', squadId));

  Future<void> completeStep(String squadId, String questId, String stepId) => db.from('quest_progress').upsert(
      {'squad_id': squadId, 'quest_id': questId, 'step_id': stepId, 'done_by': uid},
      ignoreDuplicates: true);

  // ------------------------------------------------------------ after

  Future<List<Map<String, dynamic>>> exchanges() async =>
      List<Map<String, dynamic>>.from(await db.from('exchanges').select());

  Future<void> askToConnect(String to, String eventId) => db
      .from('exchanges')
      .upsert({'from_id': uid, 'to_id': to, 'event_id': eventId}, ignoreDuplicates: true);

  /// Readable only when the exchange is mutual (row level security).
  Future<String?> handleOf(String id) async {
    final r = await db.from('contacts').select('handle').eq('user_id', id).maybeSingle();
    return r?['handle'] as String?;
  }

  Future<List<Map<String, dynamic>>> memories(String squadId) async => List<Map<String, dynamic>>.from(
      await db.from('memories').select().eq('squad_id', squadId).order('created_at'));

  Future<void> addMemory(String squadId, String text, String kind, {String? photoPath}) => db.from('memories').insert(
      {'squad_id': squadId, 'by_id': uid, 'text': text, 'kind': kind, 'photo_path': photoPath});

  /// Uploads a photo into my folder of the memories bucket; returns its path.
  Future<String> uploadPhoto(Uint8List bytes) async {
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await db.storage.from('memories').uploadBinary(path, bytes,
        fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false));
    return path;
  }

  String photoUrl(String path) => db.storage.from('memories').getPublicUrl(path);

  Future<void> logXp(String source, int xp, String detail) =>
      db.from('xp_log').insert({'user_id': uid, 'source': source, 'xp': xp, 'detail': detail});

  Future<List<Map<String, dynamic>>> xpLog() async =>
      List<Map<String, dynamic>>.from(await db.from('xp_log').select().eq('user_id', uid!).order('created_at'));

  Future<void> unlock(String achievementId) => db
      .from('achievements')
      .upsert({'user_id': uid, 'achievement_id': achievementId}, ignoreDuplicates: true);

  Future<List<String>> achievements() async =>
      [for (final r in await db.from('achievements').select().eq('user_id', uid!)) r['achievement_id'] as String];

  Future<void> stamp(PassportStamp s) => db.from('stamps').upsert({
        'user_id': uid,
        'event_id': s.eventId,
        'squad_name': s.squadName,
        'people_met': s.peopleMet,
        'collectible': s.collectible,
        'memories': s.memories.length,
      });

  Future<List<Map<String, dynamic>>> stamps() async =>
      List<Map<String, dynamic>>.from(await db.from('stamps').select().eq('user_id', uid!));

  Future<List<Map<String, dynamic>>> squadsAt(String eventId) async => List<Map<String, dynamic>>.from(
      await db.from('squads').select('*, squad_members(count)').eq('event_id', eventId).order('created_at'));

  Future<Map<String, dynamic>> organiserStats(String eventId) async =>
      Map<String, dynamic>.from((await db.rpc('organiser_stats', params: {'ev': eventId})) as Map);


  // ------------------------------------------------------------ offline hub

  @override
  String get myId => uid ?? '';

  @override
  Future<HubSnapshot> loadHub(String eventId) async {
    final r = await Future.wait([
      db.from('mesh_messages').select().eq('event_id', eventId).order('created_at').limit(100),
      db.from('announcements').select().eq('event_id', eventId).order('created_at').limit(50),
      db.from('wallet_txns').select().eq('user_id', uid!).order('created_at'),
      db.from('xp_log').select('xp').eq('user_id', uid!),
    ]);
    List<Map<String, dynamic>> l(Object o) => List<Map<String, dynamic>>.from(o as List);
    final xp = l(r[3]).fold<int>(0, (s, x) => s + ((x['xp'] as num?)?.toInt() ?? 0));
    return HubSnapshot(mesh: l(r[0]), announcements: l(r[1]), wallet: l(r[2]), xp: xp);
  }

  @override
  Future<void> sendMesh(String eventId, String senderName, String text) => db
      .from('mesh_messages')
      .insert({'event_id': eventId, 'sender_id': uid, 'sender_name': senderName, 'text': text});

  @override
  Future<void> announce(String eventId, String title, String body, String channel) => db
      .from('announcements')
      .insert({'event_id': eventId, 'author_id': uid, 'title': title, 'body': body, 'channel': channel});

  @override
  Future<void> scanPass(String userId, String eventId, String squadCode) => db.from('pass_scans').upsert(
      {'scanned_by': uid, 'user_id': userId, 'event_id': eventId, 'squad_code': squadCode},
      onConflict: 'user_id,event_id',
      ignoreDuplicates: true);

  @override
  Future<void> walletTxn({required String kind, String rail = '', String merchant = '', int amount = 0, int coins = 0}) =>
      db.from('wallet_txns').insert(
          {'user_id': uid, 'kind': kind, 'rail': rail, 'merchant': merchant, 'amount': amount, 'coins': coins});

  @override
  void listenHub(String eventId,
      {required void Function(Map<String, dynamic>) onMesh,
      required void Function(Map<String, dynamic>) onAnnouncement}) {
    listen('mesh', table: 'mesh_messages', event: PostgresChangeEvent.insert, filter: eq('event_id', eventId),
        onChange: (p) => onMesh(p.newRecord));
    listen('announce', table: 'announcements', event: PostgresChangeEvent.insert, filter: eq('event_id', eventId),
        onChange: (p) => onAnnouncement(p.newRecord));
  }

  // ------------------------------------------------------------ swipe nights

  Future<Map<String, String>> swipes() async => {
        for (final r in await db.from('swipes').select().eq('user_id', uid!)) r['event_id'] as String: r['dir'] as String
      };

  Future<void> swipe(String eventId, String dir) =>
      db.from('swipes').upsert({'user_id': uid, 'event_id': eventId, 'dir': dir}, onConflict: 'user_id,event_id');

  // ------------------------------------------------------------ pixel venue

  Future<Set<String>> bookmarks() async =>
      {for (final r in await db.from('venue_bookmarks').select().eq('user_id', uid!)) r['stall_id'] as String};

  Future<void> setBookmark(String stallId, bool on) => on
      ? db.from('venue_bookmarks').upsert({'user_id': uid, 'stall_id': stallId}, ignoreDuplicates: true)
      : db.from('venue_bookmarks').delete().eq('user_id', uid!).eq('stall_id', stallId);

  Future<Map<String, dynamic>?> avatar() async {
    final r = await db.from('profiles').select('avatar').eq('id', uid!).maybeSingle();
    final a = r?['avatar'];
    return a is Map ? Map<String, dynamic>.from(a) : null;
  }

  Future<void> saveAvatar(Map<String, dynamic> a) => db.from('profiles').update({'avatar': a}).eq('id', uid!);

  /// Live presence of everyone walking around one event's Pixel Venue.
  RealtimeChannel venuePresence(String eventId, void Function(List<Map<String, dynamic>> others) onSync) {
    final ch = db.channel('venue:$eventId', opts: const RealtimeChannelConfig(self: false));
    void emit() {
      final others = <Map<String, dynamic>>[];
      for (final s in ch.presenceState()) {
        for (final p in s.presences) {
          final m = Map<String, dynamic>.from(p.payload);
          if (m['id'] != uid) others.add(m);
        }
      }
      onSync(others);
    }

    ch
        .onPresenceSync((_) => emit())
        .onPresenceJoin((_) => emit())
        .onPresenceLeave((_) => emit())
        .subscribe();
    return ch;
  }

  // ------------------------------------------------------------ time capsule

  /// Every memory I can see: mine anywhere plus my squads', with event info.
  Future<List<Map<String, dynamic>>> capsule() async => List<Map<String, dynamic>>.from(await db
      .from('memories')
      .select('*, squads(name, event_id)')
      .order('created_at', ascending: false)
      .limit(200));

  Future<Map<String, dynamic>> addCapsuleMemory(
          {String? squadId, required String eventId, required String text, String? photoPath}) async =>
      await db
          .from('memories')
          .insert({
            'squad_id': squadId,
            'event_id': eventId,
            'by_id': uid,
            'text': text,
            'kind': photoPath == null ? 'note' : 'photo',
            'photo_path': photoPath,
          })
          .select()
          .single();

  // ------------------------------------------------------------ copilot

  Future<Map<String, dynamic>> copilot(Map<String, dynamic> body) async {
    final r = await db.functions.invoke('copilot', body: body);
    final data = r.data;
    if (data is Map && data['error'] != null) throw Exception(data['error']);
    return Map<String, dynamic>.from(data as Map);
  }

  // ------------------------------------------------------------ realtime

  RealtimeChannel listen(
    String name, {
    required String table,
    PostgresChangeFilter? filter,
    PostgresChangeEvent event = PostgresChangeEvent.all,
    required void Function(PostgresChangePayload p) onChange,
  }) {
    final ch = db
        .channel('$name-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(event: event, schema: 'public', table: table, filter: filter, callback: onChange)
        .subscribe();
    _channels.add(ch);
    return ch;
  }

  static PostgresChangeFilter eq(String column, Object value) =>
      PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: column, value: value);

  Future<void> unsubscribeAll() async {
    for (final c in _channels) {
      await db.removeChannel(c);
    }
    _channels.clear();
  }
}
