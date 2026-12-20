import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'components/transitions.dart';
import 'tokens.dart';
import 'typography.dart';

/// The app's only ThemeData. Material widgets that slip through still match
/// the brief instead of showing stock component-library styling.
ThemeData buildAhTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AhColors.cyan,
    onPrimary: AhColors.onAccent,
    secondary: AhColors.lime,
    onSecondary: AhColors.onAccent,
    error: AhColors.danger,
    onError: AhColors.onAccent,
    surface: AhColors.surface,
    onSurface: AhColors.textPrimary,
    onSurfaceVariant: AhColors.textSecondary,
    surfaceContainerLowest: AhColors.background,
    surfaceContainerLow: AhColors.surface,
    surfaceContainer: AhColors.card,
    surfaceContainerHigh: AhColors.cardRaised,
    outline: AhColors.ink,
    outlineVariant: AhColors.border,
  );

  final textTheme = TextTheme(
    displayLarge: AhText.displayL,
    displayMedium: AhText.displayM,
    headlineSmall: AhText.title,
    titleLarge: AhText.title,
    titleMedium: AhText.heading,
    bodyLarge: AhText.bodyL,
    bodyMedium: AhText.body,
    bodySmall: AhText.secondary,
    labelLarge: AhText.button,
    labelMedium: AhText.caption,
    labelSmall: AhText.overline,
  );

  final inputBorder = OutlineInputBorder(
    borderRadius: AhRadius.mdAll,
    borderSide: const BorderSide(color: AhColors.ink, width: AhStroke.regular),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AhColors.background,
    canvasColor: AhColors.background,
    // Package fonts register as packages/<pkg>/<family>.
    fontFamily: 'packages/afterhours_theme/ComicNeue',
    textTheme: textTheme,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dividerTheme: const DividerThemeData(color: AhColors.border, thickness: 1.5, space: 1.5),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AhText.heading,
      iconTheme: const IconThemeData(color: AhColors.textPrimary),
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AhColors.background,
      ),
    ),
    iconTheme: const IconThemeData(color: AhColors.textPrimary, size: 22),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AhColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: AhSpace.md, vertical: AhSpace.md),
      hintStyle: AhText.body.copyWith(color: AhColors.textMuted),
      labelStyle: AhText.secondary,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AhColors.cyan, width: AhStroke.bold)),
      errorBorder: inputBorder.copyWith(borderSide: const BorderSide(color: AhColors.danger, width: AhStroke.regular)),
      focusedErrorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AhColors.danger, width: AhStroke.bold)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AhColors.surface,
      modalBackgroundColor: AhColors.surface,
      showDragHandle: true,
      dragHandleColor: AhColors.ink,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
        borderRadius: BorderRadius.vertical(top: Radius.circular(AhRadius.xl)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AhColors.surface,
      shape: const RoundedRectangleBorder(
          side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
          borderRadius: AhRadius.lgAll),
      titleTextStyle: AhText.heading,
      contentTextStyle: AhText.secondary,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AhColors.lime,
      contentTextStyle: AhText.bodyStrong,
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(
          side: BorderSide(color: AhColors.ink, width: AhStroke.regular),
          borderRadius: AhRadius.mdAll),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AhColors.card : AhColors.textMuted),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AhColors.cyan : AhColors.card),
      trackOutlineColor: WidgetStateProperty.all(AhColors.ink),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AhColors.cyan,
      linearTrackColor: AhColors.surface,
      circularTrackColor: Colors.transparent,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ComicPageTransitionsBuilder(),
      TargetPlatform.iOS: ComicPageTransitionsBuilder(),
      TargetPlatform.macOS: ComicPageTransitionsBuilder(),
      TargetPlatform.linux: ComicPageTransitionsBuilder(),
    }),
  );
}
