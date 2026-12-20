import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/store.dart';
import '../widgets/common.dart';

/// What a meetup QR encodes: the squad and its code.
String meetupPayload(Squad s) => 'afterhours://checkin/${s.id}/${s.meetupCode}';

/// Pulls the code out of a scanned QR, or takes a typed code as is.
String? codeFrom(String raw) {
  final t = raw.trim();
  if (t.startsWith('afterhours://checkin/')) return t.split('/').last;
  return t.isEmpty ? null : t;
}

/// Shows the squad's meetup QR so a squadmate can scan in.
Future<void> showSquadCode(BuildContext context, Squad s) => showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AhColors.card,
        shape: RoundedRectangleBorder(
            borderRadius: AhRadius.lgAll, side: const BorderSide(color: AhColors.ink, width: AhStroke.regular)),
        child: Padding(
          padding: const EdgeInsets.all(AhSpace.lg),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${s.meetupPoint.toUpperCase()} CHECK-IN', style: AhText.overline),
            const SizedBox(height: AhSpace.sm),
            MeetupQr(squad: s, size: 220),
            const SizedBox(height: AhSpace.sm),
            Text(s.meetupCode, style: AhText.numberL.copyWith(letterSpacing: 6)),
            const SizedBox(height: AhSpace.xs),
            Text('Squadmates scan this at ${s.meetupPoint}, or type the code.',
                textAlign: TextAlign.center, style: AhText.secondary),
          ]),
        ),
      ),
    );

class MeetupQr extends StatelessWidget {
  final Squad squad;
  final double size;
  const MeetupQr({super.key, required this.squad, this.size = 180});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: AhRadius.mdAll,
          border: Border.all(color: AhColors.ink, width: AhStroke.regular),
        ),
        child: QrImageView(
          data: meetupPayload(squad),
          size: size,
          padding: EdgeInsets.zero,
          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AhColors.ink),
          dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AhColors.ink),
        ),
      );
}

/// Scan the meetup QR (posted at the meetup point, or on a squadmate's
/// phone) to check in. Typing the code works too.
class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _msg;
  final _scanner = MobileScannerController(formats: const [BarcodeFormat.qrCode]);

  @override
  void dispose() {
    _code.dispose();
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _submit(String raw) async {
    final code = codeFrom(raw);
    if (code == null || _busy) return;
    setState(() {
      _busy = true;
      _msg = null;
    });
    final ok = await StoreScope.read(context).checkIn(code);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _msg = 'That code isn\'t for your squad. Check the QR at the meetup point.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.squad;
    return PageScaffold(
      title: 'Check in',
      child: ListView(padding: const EdgeInsets.fromLTRB(AhSpace.page, AhSpace.xs, AhSpace.page, AhSpace.xxl), children: [
        if (s != null)
          Text('Find the ${s.meetupPoint} QR and scan it, or scan a squadmate\'s phone once they\'re in.',
              style: AhText.body),
        const SizedBox(height: AhSpace.md),

          ClipRRect(
            borderRadius: AhRadius.lgAll,
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                color: AhColors.ink,
                border: Border.all(color: AhColors.ink, width: AhStroke.bold),
              ),
              child: Stack(fit: StackFit.expand, children: [
                MobileScanner(
                  controller: _scanner,
                  onDetect: (capture) {
                    for (final b in capture.barcodes) {
                      final v = b.rawValue;
                      if (v != null) {
                        _submit(v);
                        break;
                      }
                    }
                  },
                  errorBuilder: (context, e) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AhSpace.md),
                      child: Text('Camera unavailable (${e.errorCode.name}). Type the code below.',
                          textAlign: TextAlign.center, style: AhText.body.copyWith(color: Colors.white)),
                    ),
                  ),
                ),
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        borderRadius: AhRadius.mdAll,
                        border: Border.all(color: AhColors.lime, width: 4),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        const SizedBox(height: AhSpace.md),
        const SectionHeader('Or type the code'),
        const SizedBox(height: AhSpace.xs),
        Row(children: [
          Expanded(
            child: TextField(
              key: const ValueKey('checkin-code'),
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              style: AhText.bodyStrong.copyWith(letterSpacing: 4),
              decoration: const InputDecoration(hintText: 'ABC123', isDense: true),
              onSubmitted: _submit,
            ),
          ),
          const SizedBox(width: AhSpace.xs),
          AhButton(label: 'Check in', compact: true, onPressed: _busy ? null : () async => _submit(_code.text)),
        ]),
        if (_msg != null) ...[
          const SizedBox(height: AhSpace.sm),
          Text(_msg!, style: AhText.bodyStrong.copyWith(color: AhColors.danger)),
        ],
        if (s != null) ...[
          const SizedBox(height: AhSpace.md),
          AhButton(
            label: 'Demo scan venue QR (${s.meetupCode})',
            icon: Icons.qr_code_scanner_rounded,
            variant: AhButtonVariant.secondary,
            onPressed: _busy ? null : () async => _submit(meetupPayload(s)),
          ),
        ],
        const SizedBox(height: AhSpace.md),
        Text(
            store.isLive
                ? 'The organiser dashboard shows each squad\'s meetup QR, ready to print and post at the spot.'
                : 'Demo: the meetup QR for your squad is on the Organiser dashboard (Discover, top right).',
            style: AhText.caption),
      ]),
    );
  }
}
