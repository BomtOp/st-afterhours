import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/offline_hub.dart';
import '../data/store.dart';
import '../widgets/common.dart';

/// Unified Offline & Safety Hub implementing all 10 offline-resilience features:
/// 1. Offline Event Access        6. Digital Wallet Support
/// 2. Offline Group Info          7. Preloaded Notifications
/// 3. Bluetooth Communication     8. Local Event Updates
/// 4. Offline QR Check-in         9. Automatic Synchronization
/// 5. Offline Payments           10. Emergency Communication
class OfflineHubScreen extends StatefulWidget {
  final int initialTab;
  const OfflineHubScreen({super.key, this.initialTab = 0});

  @override
  State<OfflineHubScreen> createState() => _OfflineHubScreenState();
}

class _OfflineHubScreenState extends State<OfflineHubScreen> {
  late int _tab = widget.initialTab;

  static const _tabs = [
    (label: 'Sync', icon: Icons.sync_rounded),
    (label: 'QR & Pay', icon: Icons.qr_code_2_rounded),
    (label: 'BLE Mesh', icon: Icons.bluetooth_searching_rounded),
    (label: 'Alerts', icon: Icons.notifications_active_rounded),
    (label: 'Safety', icon: Icons.health_and_safety_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hub = store.offline;
    if (store.squad != null && hub.cachedSquad?.id != store.squad!.id) {
      hub.cacheSquad(store.squad);
    }

    return PageScaffold(
      title: 'Offline & Safety',
      child: Column(children: [
        // Top connectivity & sync status bar
        Padding(
          padding: const EdgeInsets.fromLTRB(AhSpace.page, 0, AhSpace.page, AhSpace.sm),
          child: AhCard(
            color: hub.isOnline ? AhColors.limeSoft : AhColors.pinkSoft,
            padding: const EdgeInsets.symmetric(horizontal: AhSpace.md, vertical: AhSpace.sm),
            child: Row(children: [
              Icon(
                hub.isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                color: AhColors.ink,
                size: 20,
              ),
              const SizedBox(width: AhSpace.xs),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    hub.isOnline ? 'ONLINE · AUTO-SYNC READY' : 'OFFLINE MODE · LOCAL DATA ACTIVE',
                    style: AhText.overline,
                  ),
                  Text(
                    hub.pendingSyncCount == 0
                        ? 'All events, squad info & passes cached locally'
                        : '${hub.pendingSyncCount} item(s) queued — will auto-sync on reconnect',
                    style: AhText.caption,
                  ),
                ]),
              ),
              Switch(
                value: hub.isOnline,
                activeThumbColor: AhColors.ink,
                activeTrackColor: AhColors.lime,
                onChanged: (v) {
                  final before = hub.pendingSyncCount;
                  hub.setOnline(v);
                  if (v && before > 0 && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Back online — synced $before queued item(s).')),
                    );
                  }
                },
              ),
            ]),
          ),
        ),
        // Section selector pills
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AhSpace.page),
            scrollDirection: Axis.horizontal,
            itemCount: _tabs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: AhPill(
                _tabs[i].label,
                icon: _tabs[i].icon,
                tone: _tab == i ? PillTone.lime : PillTone.neutral,
              ),
            ),
          ),
        ),
        const SizedBox(height: AhSpace.sm),
        Expanded(
          child: switch (_tab) {
            0 => const _SyncAndCacheView(),
            1 => const _QrAndPaymentsView(),
            2 => const _BluetoothMeshView(),
            3 => const _AlertsAndUpdatesView(),
            _ => const _EmergencySafetyView(),
          },
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 0: 1. Offline Events · 2. Offline Group Info · 9. Automatic Sync
// ---------------------------------------------------------------------------

class _SyncAndCacheView extends StatelessWidget {
  const _SyncAndCacheView();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hub = store.offline;
    final sq = hub.cachedSquad;

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        const SectionHeader('Automatic sync queue'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(
                  hub.pendingSyncCount == 0
                      ? 'Everything is synced.'
                      : '${hub.pendingSyncCount} offline action(s) waiting for signal.',
                  style: AhText.bodyStrong,
                ),
              ),
              AhButton(
                label: 'Sync now',
                compact: true,
                expand: false,
                variant: AhButtonVariant.primary,
                onPressed: hub.isOnline
                    ? () async {
                        hub.syncNow();
                      }
                    : null,
              ),
            ]),
            if (hub.syncQueue.isNotEmpty) ...[
              const SizedBox(height: AhSpace.sm),
              for (final item in hub.syncQueue)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    AhPill(item.kind.toUpperCase(), tone: PillTone.lime),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item.summary, style: AhText.caption)),
                  ]),
                ),
            ],
          ]),
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Offline squad & meetup'),
        const SizedBox(height: AhSpace.xs),
        if (sq == null)
          AhCard(
            child: Text(
              'Join a squad at any event to store meetup point, code, members and chat locally for zero-signal access.',
              style: AhText.secondary,
            ),
          )
        else
          AhCard(
            color: AhColors.cyanSoft,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sq.name, style: AhText.heading),
              const SizedBox(height: 2),
              Text('${sq.eventTitle} · Meetup: ${sq.meetupPoint}', style: AhText.secondary),
              const SizedBox(height: AhSpace.xs),
              Wrap(spacing: 6, runSpacing: 6, children: [
                AhPill('CODE ${sq.meetupCode}', tone: PillTone.lime),
                for (final name in sq.memberNames) AhPill(name, tone: PillTone.neutral),
              ]),
            ]),
          ),
        const SizedBox(height: AhSpace.lg),
        SectionHeader('Cached events (${hub.cachedEvents.length})'),
        const SizedBox(height: AhSpace.xs),
        for (final ev in hub.cachedEvents) ...[
          AhCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(ev.title, style: AhText.bodyStrong)),
                AhPill(ev.price == 0 ? 'FREE' : '₹${ev.price}', tone: PillTone.neutral),
              ]),
              const SizedBox(height: 2),
              Text('${ev.venue} · ${ev.category}', style: AhText.caption),
              if (ev.activities.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(ev.activities.join(' · '), style: AhText.secondary, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
          const SizedBox(height: AhSpace.xs),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 1: 4. Offline QR Check-in · 5. Offline Payments · 6. Digital Wallet
// ---------------------------------------------------------------------------

class _QrAndPaymentsView extends StatefulWidget {
  const _QrAndPaymentsView();

  @override
  State<_QrAndPaymentsView> createState() => _QrAndPaymentsViewState();
}

class _QrAndPaymentsViewState extends State<_QrAndPaymentsView> {
  final _verifyCtrl = TextEditingController();
  String? _verifyResult;
  bool? _verifyOk;

  final _merchantCtrl = TextEditingController(text: 'Neon Nights Food Stall');
  final _amountCtrl = TextEditingController(text: '150');
  String? _payFeedback;

  @override
  void dispose() {
    _verifyCtrl.dispose();
    _merchantCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hub = store.offline;
    final ev = store.event(store.focusEventId);
    final pass = hub.buildPass(event: ev, me: store.me, squad: store.squad);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        const SectionHeader('Offline QR event pass'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          color: AhColors.card,
          child: Column(children: [
            Text(ev.title.toUpperCase(), style: AhText.overline),
            const SizedBox(height: AhSpace.sm),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AhRadius.mdAll,
                border: Border.all(color: AhColors.ink, width: AhStroke.regular),
              ),
              child: QrImageView(
                data: pass.qrPayload,
                size: 170,
                padding: EdgeInsets.zero,
                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AhColors.ink),
                dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AhColors.ink),
              ),
            ),
            const SizedBox(height: AhSpace.xs),
            Text('${store.me.name} · Squad ${pass.squadCode}', style: AhText.bodyStrong),
            const SizedBox(height: 4),
            Text(
              'Stored locally with a tamper-evident checksum for organiser-side offline verification.',
              textAlign: TextAlign.center,
              style: AhText.caption,
            ),
            const SizedBox(height: AhSpace.sm),
            AhButton(
              label: 'Copy pass payload to test verifier',
              compact: true,
              variant: AhButtonVariant.secondary,
              onPressed: () async {
                _verifyCtrl.text = pass.qrPayload;
                await Clipboard.setData(ClipboardData(text: pass.qrPayload));
                setState(() {});
              },
            ),
          ]),
        ),
        const SizedBox(height: AhSpace.md),
        const SectionHeader('Organiser offline verifier'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: _verifyCtrl,
              decoration: const InputDecoration(
                hintText: 'Paste or scan afterhours://pass/v1/...',
                isDense: true,
              ),
            ),
            const SizedBox(height: AhSpace.sm),
            AhButton(
              label: 'Verify offline pass',
              compact: true,
              onPressed: () async {
                final res = hub.verifyAndRecordPass(_verifyCtrl.text);
                setState(() {
                  _verifyOk = res.valid;
                  _verifyResult = res.reason;
                });
              },
            ),
            if (_verifyResult != null) ...[
              const SizedBox(height: AhSpace.xs),
              Text(
                _verifyResult!,
                style: AhText.caption.copyWith(
                  color: _verifyOk == true ? AhColors.success : AhColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (hub.verifiedPasses.isNotEmpty) ...[
              const SizedBox(height: AhSpace.xs),
              Text('Verified on this device: ${hub.verifiedPasses.length}', style: AhText.caption),
            ],
          ]),
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Offline digital wallet'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          color: AhColors.limeSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(hub.activeRail.label.toUpperCase(), style: AhText.overline),
            const SizedBox(height: 2),
            Text('₹${hub.walletBalance}', style: AhText.numberL),
            const SizedBox(height: 2),
            Text(hub.activeRail.complianceNote, style: AhText.caption),
            const SizedBox(height: AhSpace.sm),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final rail in WalletRail.values)
                GestureDetector(
                  onTap: () => hub.selectWalletRail(rail),
                  child: AhPill(
                    rail.label,
                    tone: hub.activeRail == rail ? PillTone.lime : PillTone.neutral,
                  ),
                ),
            ]),
            const SizedBox(height: AhSpace.sm),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _merchantCtrl,
                  decoration: const InputDecoration(labelText: 'Stall / Merchant', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 90,
                child: TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '₹ Amount', isDense: true),
                ),
              ),
            ]),
            const SizedBox(height: AhSpace.sm),
            Row(children: [
              Expanded(
                child: AhButton(
                  label: 'Pay offline',
                  compact: true,
                  onPressed: () async {
                    final amt = int.tryParse(_amountCtrl.text.trim()) ?? 0;
                    final err = hub.payOffline(merchant: _merchantCtrl.text.trim(), amount: amt);
                    setState(() => _payFeedback = err ?? 'Paid ₹$amt offline! Queued for settlement.');
                  },
                ),
              ),
              const SizedBox(width: 8),
              AhButton(
                label: '+₹200 top-up',
                compact: true,
                expand: false,
                variant: AhButtonVariant.secondary,
                onPressed: () async {
                  final err = hub.topUpWallet(200);
                  setState(() => _payFeedback = err ?? 'Added ₹200 to ${hub.activeRail.label}.');
                },
              ),
            ]),
            if (_payFeedback != null) ...[
              const SizedBox(height: AhSpace.xs),
              Text(_payFeedback!, style: AhText.caption.copyWith(fontWeight: FontWeight.w700)),
            ],
          ]),
        ),
        const SizedBox(height: AhSpace.md),
        const SectionHeader('1-tap squad UPI bill split'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          color: AhColors.cyanSoft,
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Split tickets or food evenly', style: AhText.bodyStrong),
                Text(
                  '${store.squad?.members.length ?? 4} squadmates · ₹600 total = ₹${(600 / (store.squad?.members.length ?? 4)).ceil()} each',
                  style: AhText.caption,
                ),
              ]),
            ),
            AhButton(
              label: 'Split ₹600',
              compact: true,
              expand: false,
              onPressed: () async {
                final msg = hub.splitSquadBill(
                  label: 'Fest Snacks & Tickets',
                  totalAmount: 600,
                  members: store.squad?.members.length ?? 4,
                );
                setState(() => _payFeedback = msg);
              },
            ),
          ]),
        ),
        const SizedBox(height: AhSpace.md),
        SectionHeader('Student Tribe · ${hub.stCoins} st. Coins'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Redeem XP & quest coins at sponsor stalls', style: AhText.caption),
            const SizedBox(height: AhSpace.xs),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final perk in const [
                (title: '20% Off Dough Bites', cost: 100),
                (title: 'Silent Disco VIP', cost: 150),
                (title: 'st. Merch Voucher', cost: 200),
              ])
                GestureDetector(
                  onTap: () {
                    final err = hub.redeemStCoins(perkTitle: perk.title, cost: perk.cost);
                    setState(() => _payFeedback = err ?? 'Redeemed ${perk.title}!');
                  },
                  child: AhPill('${perk.title} · ${perk.cost} 🪙', tone: PillTone.lime),
                ),
            ]),
            if (hub.redeemedPerks.isNotEmpty) ...[
              const SizedBox(height: AhSpace.xs),
              Text('Redeemed: ${hub.redeemedPerks.first}', style: AhText.caption),
            ],
          ]),
        ),
        if (hub.transactions.isNotEmpty) ...[
          const SizedBox(height: AhSpace.sm),
          for (final t in hub.transactions.take(5)) ...[
            AhCard(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.merchant, style: AhText.bodyStrong),
                    Text('${t.id} · ${t.rail.label}', style: AhText.caption),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('-₹${t.amount}', style: AhText.bodyStrong),
                  AhPill(t.settled ? 'SETTLED' : 'PENDING SYNC', tone: t.settled ? PillTone.lime : PillTone.neutral),
                ]),
              ]),
            ),
            const SizedBox(height: AhSpace.xs),
          ],
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 2: 3. Bluetooth Communication (Nearby Squad Mesh)
// ---------------------------------------------------------------------------

class _BluetoothMeshView extends StatefulWidget {
  const _BluetoothMeshView();

  @override
  State<_BluetoothMeshView> createState() => _BluetoothMeshViewState();
}

class _BluetoothMeshViewState extends State<_BluetoothMeshView> {
  final _msgCtrl = TextEditingController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hub = store.offline;

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        AhCard(
          color: hub.bleActive ? AhColors.cyanSoft : AhColors.card,
          child: Row(children: [
            const Icon(Icons.bluetooth_rounded, size: 28, color: AhColors.ink),
            const SizedBox(width: AhSpace.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(hub.bleActive ? 'BLE SQUAD MESH ACTIVE' : 'BLUETOOTH MESH OFF', style: AhText.overline),
                Text(
                  hub.bleActive
                      ? '${hub.nearbyPeers.length} nearby squadmate(s) in range'
                      : 'Turn on to message nearby squadmates without mobile data.',
                  style: AhText.caption,
                ),
              ]),
            ),
            AhButton(
              label: hub.bleActive ? 'Stop' : 'Scan',
              compact: true,
              expand: false,
              onPressed: () async {
                hub.toggleBluetoothMesh(squad: store.squad);
              },
            ),
          ]),
        ),
        if (hub.bleActive) ...[
          const SizedBox(height: AhSpace.md),
          const SectionHeader('Nearby peers'),
          const SizedBox(height: AhSpace.xs),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final p in hub.nearbyPeers)
              AhPill('${p.name} · ${p.distanceLabel} (${p.rssi} dBm)', tone: PillTone.lime),
          ]),
          const SizedBox(height: AhSpace.md),
          const SectionHeader('Peer-to-peer squad chat'),
          const SizedBox(height: AhSpace.xs),
          for (final m in hub.meshMessages) ...[
            AhCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(m.from, style: AhText.bodyStrong)),
                  AhPill(m.transport, tone: PillTone.neutral),
                ]),
                const SizedBox(height: 4),
                Text(m.text, style: AhText.body),
              ]),
            ),
            const SizedBox(height: AhSpace.xs),
          ],
          const SizedBox(height: AhSpace.xs),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _msgCtrl,
                decoration: const InputDecoration(hintText: 'Ping nearby squad over BLE…', isDense: true),
              ),
            ),
            const SizedBox(width: 8),
            AhButton(
              label: 'Send',
              compact: true,
              expand: false,
              onPressed: () async {
                hub.sendMeshMessage(store.me.firstName.isEmpty ? 'You' : store.me.firstName, _msgCtrl.text);
                _msgCtrl.clear();
              },
            ),
          ]),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 3: 7. Preloaded Notifications · 8. Local Event Updates
// ---------------------------------------------------------------------------

class _AlertsAndUpdatesView extends StatefulWidget {
  const _AlertsAndUpdatesView();

  @override
  State<_AlertsAndUpdatesView> createState() => _AlertsAndUpdatesViewState();
}

class _AlertsAndUpdatesViewState extends State<_AlertsAndUpdatesView> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  String _channel = 'Local Wi-Fi';

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hub = store.offline;

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        const SectionHeader('Preloaded schedule & reminders'),
        const SizedBox(height: AhSpace.xs),
        if (hub.reminders.isEmpty)
          AhCard(child: Text('All preloaded reminders cleared.', style: AhText.secondary))
        else
          for (final r in hub.reminders) ...[
            AhCard(
              color: r.important ? AhColors.limeSoft : AhColors.card,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AhPill(r.timeLabel, tone: r.important ? PillTone.lime : PillTone.neutral),
                const SizedBox(width: AhSpace.sm),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.title, style: AhText.bodyStrong),
                    const SizedBox(height: 2),
                    Text(r.body, style: AhText.caption),
                  ]),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => hub.dismissReminder(r.id),
                ),
              ]),
            ),
            const SizedBox(height: AhSpace.xs),
          ],
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Local event updates (Wi-Fi / BLE)'),
        const SizedBox(height: AhSpace.xs),
        for (final u in hub.localUpdates) ...[
          AhCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(u.title, style: AhText.bodyStrong)),
                AhPill(u.channel, tone: PillTone.lime),
              ]),
              const SizedBox(height: 4),
              Text(u.body, style: AhText.body),
            ]),
          ),
          const SizedBox(height: AhSpace.xs),
        ],
        const SizedBox(height: AhSpace.md),
        const SectionHeader('Organiser local broadcast'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Update headline', isDense: true),
            ),
            const SizedBox(height: AhSpace.xs),
            TextField(
              controller: _bodyCtrl,
              decoration: const InputDecoration(labelText: 'Announcement details', isDense: true),
            ),
            const SizedBox(height: AhSpace.sm),
            Row(children: [
              for (final ch in const ['Local Wi-Fi', 'BLE Beacon']) ...[
                GestureDetector(
                  onTap: () => setState(() => _channel = ch),
                  child: AhPill(ch, tone: _channel == ch ? PillTone.lime : PillTone.neutral),
                ),
                const SizedBox(width: 6),
              ],
              const Spacer(),
              AhButton(
                label: 'Broadcast',
                compact: true,
                expand: false,
                onPressed: () async {
                  hub.broadcastLocalUpdate(
                    eventId: store.focusEventId,
                    title: _titleCtrl.text,
                    body: _bodyCtrl.text,
                    channel: _channel,
                  );
                  _titleCtrl.clear();
                  _bodyCtrl.clear();
                },
              ),
            ]),
          ]),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 4: 10. Emergency Communication (Contacts, Offline Venue Map, Guide)
// ---------------------------------------------------------------------------

class _EmergencySafetyView extends StatelessWidget {
  const _EmergencySafetyView();

  @override
  Widget build(BuildContext context) {
    final hub = StoreScope.of(context).offline;

    return ListView(
      padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl),
      children: [
        const SectionHeader('Preloaded emergency contacts'),
        const SizedBox(height: AhSpace.xs),
        for (final c in hub.emergencyContacts) ...[
          AhCard(
            color: c.phone == '112' ? AhColors.pinkSoft : AhColors.card,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.role, style: AhText.bodyStrong),
                  Text(c.note, style: AhText.caption),
                ]),
              ),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: c.phone));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Copied ${c.role}: ${c.phone}')),
                  );
                },
                child: AhPill(c.phone, icon: Icons.call_rounded, tone: PillTone.lime),
              ),
            ]),
          ),
          const SizedBox(height: AhSpace.xs),
        ],
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Offline venue safety map'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          padding: const EdgeInsets.all(AhSpace.sm),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 200,
              width: double.infinity,
              child: CustomPaint(
                painter: _VenueSafetyMapPainter(hub.venueSafetyZones),
              ),
            ),
            const SizedBox(height: AhSpace.xs),
            const Wrap(spacing: 8, runSpacing: 4, children: [
              AhPill('Green: Exits', tone: PillTone.lime),
              AhPill('Pink: Medical', tone: PillTone.neutral),
              AhPill('Cyan: Security / Assembly', tone: PillTone.neutral),
            ]),
          ]),
        ),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('Safety instructions'),
        const SizedBox(height: AhSpace.xs),
        AhCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (i, line) in hub.safetyInstructions.indexed) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${i + 1}. ', style: AhText.bodyStrong),
                Expanded(child: Text(line, style: AhText.body)),
              ]),
              if (i < hub.safetyInstructions.length - 1) const SizedBox(height: 6),
            ],
          ]),
        ),
      ],
    );
  }
}

class _VenueSafetyMapPainter extends CustomPainter {
  final List<SafetyZone> zones;
  _VenueSafetyMapPainter(this.zones);

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = AhColors.surface;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)), bg);

    final border = Paint()
      ..color = AhColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)), border);

    // Subtle walking paths
    final pathPaint = Paint()
      ..color = AhColors.ink.withValues(alpha: 0.15)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(size.width * 0.5, 0), Offset(size.width * 0.5, size.height), pathPaint);
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), pathPaint);

    for (final z in zones) {
      final pos = Offset(size.width * z.x, size.height * z.y);
      final color = switch (z.kind) {
        'exit' => AhColors.lime,
        'medical' => AhColors.pink,
        'security' || 'assembly' => AhColors.cyan,
        _ => AhColors.purple,
      };
      canvas.drawCircle(pos, 10, Paint()..color = color);
      canvas.drawCircle(pos, 10, border);

      final tp = TextPainter(
        text: TextSpan(
          text: z.name,
          style: const TextStyle(color: AhColors.ink, fontSize: 10, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (pos.dx - tp.width / 2).clamp(4.0, size.width - tp.width - 4.0);
      final dy = (pos.dy + 12).clamp(4.0, size.height - tp.height - 4.0);
      tp.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(covariant _VenueSafetyMapPainter oldDelegate) => false;
}
