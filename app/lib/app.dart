import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import 'data/store.dart';
import 'screens/onboarding.dart';
import 'widgets/common.dart';

class AfterhoursApp extends StatefulWidget {
  final AppStore? store;
  final Widget? home;
  const AfterhoursApp({super.key, this.store, this.home});

  @override
  State<AfterhoursApp> createState() => _AfterhoursAppState();
}

class _AfterhoursAppState extends State<AfterhoursApp> {
  late final AppStore _store = widget.store ?? AppStore();

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: _store,
      child: MaterialApp(
        title: 'St. AFTERHOURS',
        debugShowCheckedModeBanner: false,
        theme: buildAhTheme(),
        builder: (context, child) => CelebrationHost(
          // Phone-width column on wide screens, so the web build reads as an app.
          child: ColoredBox(
            color: AhColors.surface,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: MediaQuery.sizeOf(context).width > 520
                        ? const Border.symmetric(vertical: BorderSide(color: AhColors.ink, width: AhStroke.regular))
                        : null,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
        home: widget.home ?? const SplashScreen(),
      ),
    );
  }
}
