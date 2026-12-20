import 'dart:async';

import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../data/live.dart';
import '../data/store.dart';
import 'onboarding.dart';
import 'shell.dart';

/// Live mode entry: sign in, load everything, then onboarding or home.
class AuthGate extends StatefulWidget {
  final Live live;
  const AuthGate({super.key, required this.live});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<dynamic>? _sub;
  String? _bootedFor;

  @override
  void initState() {
    super.initState();
    _sub = widget.live.authChanges.listen((_) => _maybeBoot());
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeBoot());
  }

  void _maybeBoot() {
    if (!mounted) return;
    final uid = widget.live.uid;
    if (uid != null && _bootedFor != uid) {
      _bootedFor = uid;
      StoreScope.read(context).boot();
    }
    if (uid == null) _bootedFor = null;
    setState(() {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _continueAsGuest() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.live.signInAsGuest();
    } catch (_) {
      // If Anonymous Sign-Ins are disabled on Supabase, jump straight into the full offline demo.
      if (!mounted) return;
      await Navigator.of(context, rootNavigator: true)
          .pushAndRemoveUntil(comicRoute(const AfterhoursApp()), (_) => false);
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    if (widget.live.uid == null) return SignInScreen(live: widget.live);
    if (!store.ready) {
      return const Scaffold(
        body: ComicPaper(child: Center(child: CircularProgressIndicator())),
      );
    }
    if (!store.onboarded) return const SplashScreen();
    return const HomeShell();
  }
}

class SignInScreen extends StatefulWidget {
  final Live live;
  const SignInScreen({super.key, required this.live});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signUp) {
        await widget.live.signUp(_email.text, _password.text);
      } else {
        await widget.live.signIn(_email.text, _password.text);
      }
    } catch (e) {
      final msg = '$e';
      setState(() => _error = msg.contains('message:') ? msg.split('message:').last.split(',').first.trim() : msg);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _continueAsGuest() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.live.signInAsGuest();
    } catch (_) {
      // If Anonymous Sign-Ins are disabled on Supabase, jump straight into the full offline demo.
      if (!mounted) return;
      await Navigator.of(context, rootNavigator: true)
          .pushAndRemoveUntil(comicRoute(const AfterhoursApp()), (_) => false);
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ComicPaper(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.all(AhSpace.page), children: [
            const SizedBox(height: AhSpace.xl),
            Transform.rotate(angle: -0.035, child: const AhPill('ST. EVENTS · CHALLENGE 03', tone: PillTone.lime)),
            const SizedBox(height: AhSpace.md),
            ComicTitle('ST.\nAFTERHOURS', style: AhText.displayL.copyWith(fontSize: 60)),
            const SizedBox(height: AhSpace.sm),
            Text('Go solo. Leave with a squad.', style: AhText.bodyL),
            const SizedBox(height: AhSpace.xl),
            AhCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(_signUp ? 'CREATE YOUR ACCOUNT' : 'WELCOME BACK', style: AhText.overline),
                const SizedBox(height: AhSpace.sm),
                TextField(
                  key: const ValueKey('email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(hintText: 'College email'),
                ),
                const SizedBox(height: AhSpace.xs),
                TextField(
                  key: const ValueKey('password'),
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(hintText: 'Password (6+ characters)'),
                  onSubmitted: (_) => _go(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AhSpace.xs),
                  Text(_error!, style: AhText.bodyStrong.copyWith(color: AhColors.danger, fontSize: 14)),
                ],
                const SizedBox(height: AhSpace.sm),
                AhButton(
                  label: _busy ? 'One sec…' : (_signUp ? 'Sign up' : 'Sign in'),
                  icon: Icons.arrow_forward_rounded,
                  onPressed: _busy ? null : _go,
                ),
                const SizedBox(height: AhSpace.xs),
                TextButton(
                  onPressed: () => setState(() {
                    _signUp = !_signUp;
                    _error = null;
                  }),
                  child: Text(_signUp ? 'I already have an account' : 'New here? Create an account',
                      style: AhText.bodyStrong.copyWith(color: AhColors.cyanInk)),
                ),
                const SizedBox(height: AhSpace.xs),
                AhButton(
                  label: 'Continue as Guest (No Email)',
                  variant: AhButtonVariant.secondary,
                  icon: Icons.bolt_rounded,
                  onPressed: _busy ? null : _continueAsGuest,
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
