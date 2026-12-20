import 'package:flutter/widgets.dart';

/// Colour tokens: comic book paper and ink.
/// The names are kept from the first design (cyan = primary pop colour,
/// lime = secondary pop colour) so every screen restyles from here.
/// Screens use these names, never raw hex values.
abstract final class AhColors {
  /// Outline and text ink. Every panel, button and figure is outlined in it.
  static const ink = Color(0xFF1B1830);

  // Surfaces: newsprint paper, lightest on top.
  static const background = Color(0xFFFFF4DA);
  static const surface = Color(0xFFFFE9B5);
  static const card = Color(0xFFFFFFFF);
  static const cardRaised = Color(0xFFFFFAEE);

  // Pop colours.
  static const cyan = Color(0xFF27A8FF); // primary: action blue
  static const lime = Color(0xFFFFD23F); // secondary: comic yellow
  static const pink = Color(0xFFFF6FB1);
  static const purple = Color(0xFF8C6BFF);
  static const orange = Color(0xFFFF9330);

  /// Darker versions of the pop colours for text and icons on white.
  static const cyanInk = Color(0xFF0A68B8);
  static const limeInk = Color(0xFF8A5A00);

  // Text.
  static const textPrimary = ink;
  static const textSecondary = Color(0xFF4A4562);
  static const textMuted = Color(0xFF7D7792);

  /// Text and icons drawn on a pop-colour fill.
  static const onAccent = ink;

  // Borders are ink: comics outline everything.
  static const border = Color(0x331B1830);
  static const borderStrong = ink;

  // Status.
  static const success = Color(0xFF22B573);
  static const warning = Color(0xFFFF9330);
  static const danger = Color(0xFFFF4D5E);

  /// Flat tints for selected states and pills.
  static const cyanSoft = Color(0xFFD5EEFF);
  static const limeSoft = Color(0xFFFFF1BA);
  static const pinkSoft = Color(0xFFFFDDEC);
  static const dangerSoft = Color(0xFFFFDCE0);
  static const warningSoft = Color(0xFFFFE6CC);

  /// Progress fill: yellow into orange, like a comic power bar.
  static const accentGradient = LinearGradient(
    colors: [lime, orange],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Paper background.
  static const backgroundGradient = LinearGradient(
    colors: [Color(0xFFFFF7E3), background],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

/// Outline widths.
abstract final class AhStroke {
  static const double thin = 1.5;
  static const double regular = 2.5;
  static const double bold = 3.5;
}

/// 4-point spacing scale. Use only these values for padding and gaps.
abstract final class AhSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Horizontal page margin.
  static const double page = 20;
}

/// One radius scale for every surface, so geometry stays consistent.
abstract final class AhRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

/// Hard, offset ink shadows: the printed-comic look. No blur, so they
/// are cheap to draw on mid-range phones.
abstract final class AhShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: AhColors.ink, offset: Offset(4, 4)),
  ];
  static const List<BoxShadow> small = [
    BoxShadow(color: AhColors.ink, offset: Offset(2, 2)),
  ];
  static const List<BoxShadow> floating = [
    BoxShadow(color: AhColors.ink, offset: Offset(6, 6)),
  ];

  /// Kept for the focused element; now a hard shadow too.
  static const List<BoxShadow> accentGlow = [
    BoxShadow(color: AhColors.ink, offset: Offset(0, 4)),
  ];
}

/// Motion standards. Every animation picks from these.
abstract final class AhMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 450);

  /// Count-ups, score rings, progress.
  static const Duration reveal = Duration(milliseconds: 900);

  /// The route-convergence moment.
  static const Duration signature = Duration(milliseconds: 2600);

  static const Curve standard = Curves.easeOutCubic;

  /// Overshoot for things that pop in: bubbles, badges, characters.
  static const Curve pop = Curves.elasticOut;
  static const Curve bouncy = Cubic(0.34, 1.56, 0.64, 1.0);
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve exit = Curves.easeInCubic;

  /// Scale a button drops to while pressed.
  static const double pressScale = 0.96;

  /// True when the user asked the OS to reduce motion. Animations must then
  /// jump to their end state.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or zero under reduced motion.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
