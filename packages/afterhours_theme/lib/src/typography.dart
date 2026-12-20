import 'package:flutter/widgets.dart';

import 'tokens.dart';

const _pkg = 'afterhours_theme';
const _fallback = ['Inter'];

TextStyle _display(double size, {double height = 1.05, double spacing = 0.6}) => TextStyle(
      fontFamily: 'Bangers',
      package: _pkg,
      fontFamilyFallback: _fallback,
      fontSize: size,
      fontWeight: FontWeight.w400,
      height: height,
      letterSpacing: spacing,
      color: AhColors.textPrimary,
    );

TextStyle _body(double size, FontWeight w, {double height = 1.35, double spacing = 0, Color? color}) =>
    TextStyle(
      fontFamily: 'ComicNeue',
      package: _pkg,
      fontFamilyFallback: _fallback,
      fontSize: size,
      fontWeight: w,
      height: height,
      letterSpacing: spacing,
      color: color ?? AhColors.textPrimary,
    );

/// Comic type scale: Bangers for headlines and big numbers (the lettering
/// of a comic cover), Comic Neue for everything you read.
abstract final class AhText {
  static final displayL = _display(46, height: 1.0, spacing: 1);
  static final displayM = _display(38, height: 1.02, spacing: 0.8);
  static final title = _display(30, spacing: 0.8);
  static final heading = _display(22, height: 1.1, spacing: 0.6);

  static final bodyL = _body(17.5, FontWeight.w700);
  static final body = _body(16, FontWeight.w400);
  static final bodyStrong = _body(16, FontWeight.w700);
  static final secondary = _body(14.5, FontWeight.w400, color: AhColors.textSecondary);
  static final caption = _body(13, FontWeight.w700, height: 1.25, color: AhColors.textSecondary);

  /// Section labels.
  static final overline = _display(15, height: 1.1, spacing: 1.4).copyWith(color: AhColors.ink);
  static final button = _display(21, height: 1.0, spacing: 1.2);

  static const _tabular = [FontFeature.tabularFigures()];

  /// Large numbers: scores, rupees, minutes.
  static final numberXL = _display(58, height: 0.95, spacing: 1).copyWith(fontFeatures: _tabular);
  static final numberL = _display(34, height: 1.0, spacing: 0.8).copyWith(fontFeatures: _tabular);
  static final numberM = _body(18, FontWeight.w700, height: 1.15).copyWith(fontFeatures: _tabular);
  static final numberS = _body(14, FontWeight.w700, height: 1.15).copyWith(fontFeatures: _tabular);
}
