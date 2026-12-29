import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// The steps of the Classes & Courses frames (2A-3C, 5A-5C, 7A-7E) that fall
/// between two spacing tokens, built from the tokens.
abstract final class ClassFrame {
  static const double _px = DabblerSizing.borderDefault;

  /// `gap:1px`: a row's title and its line under it.
  static const double gapHair = _px;

  /// `gap:2px`: a label and its value.
  static const double gapLabel = _px * 2;

  /// `gap:4px`: About and its text.
  static const double gapAbout = DabblerSpacing.space1 + _px;

  /// `gap:5px`: tags in a row, a glyph and its words.
  static const double gapTag = DabblerSpacing.space2 - _px;

  /// `gap:7px`: the two lines of the 7A summary card.
  static const double gapSummary = DabblerSpacing.space2 + _px;

  /// `gap:8px`: a card's lines, a bar's rows.
  static const double gapLine = DabblerSpacing.space3 - _px;

  /// `gap:10px`: a list row's parts.
  static const double gapRow = DabblerSpacing.space3 + _px;

  /// `gap:11px`: the date tile and the price beside its note.
  static const double gapTile = DabblerSpacing.space4 - _px;

  /// `padding:14px`, of a box without a hairline.
  static const double inset = DabblerSpacing.space5 - _px;

  /// `padding:14px` inside a 1px hairline.
  static const double cardInset = DabblerSpacing.space5;

  /// `padding:12px` inside a 1px hairline.
  static const double cardInsetTight = DabblerSpacing.space4 + _px;

  /// `padding:10px` inside a 1px hairline.
  static const double cardInsetSmall = DabblerSpacing.space3 + _px * 2;

  /// The 14 glyph of a status or meta line.
  static const double glyphLine = DabblerSizing.iconInline - _px;

  /// The 16 money glyph of the Pay at venue note.
  static const double glyphNote = DabblerSizing.iconInline + _px;

  /// The 20 glyph of a strip.
  static const double glyphStrip = DabblerPageHeader.actionIconSize;

  /// The 26 and 28 glyphs of a sheet's tile.
  static const double glyphSheet = DabblerSizing.iconMd + _px * 2;
  static const double glyphSheetLarge = glyphSheet + _px * 2;

  /// The 44 tick of 7A.
  static const double glyphOutcome = DabblerSizing.touchTargetMin - _px;

  /// The 38 date tile.
  static const double dateTile = DabblerSpacing.space10 + _px * 2;

  /// The 52 and 56 tiles of a sheet.
  static const double sheetTile = DabblerSpacing.space11 + gapAbout;
  static const double sheetTileLarge = sheetTile + gapAbout;

  /// The 28 number of a session and the 26 of a waitlist step.
  static const double sessionDot = DabblerSpacing.space8 + gapAbout;
  static const double stepDot = DabblerSpacing.space8 + gapLabel;

  /// The session chip of 5C: 12px type at its natural line in `8px 12px`
  /// and the hairline, 32 in the Latin face and 35 in the Arabic one.
  static const double chipHeight = glyphStrip + DabblerSpacing.space4;
  static const double chipHeightArabic = chipHeight + DabblerSpacing.space1;

  static const EdgeInsetsDirectional chipInset =
      EdgeInsetsDirectional.symmetric(horizontal: cardInsetTight);

  /// The picked chip has no hairline, so its words sit a hairline higher.
  static const EdgeInsetsDirectional chipInsetSelected =
      EdgeInsetsDirectional.only(
        start: DabblerSpacing.space4,
        end: DabblerSpacing.space4,
        bottom: gapLabel,
      );

  /// `padding-top:10px` over the Cancel link of 5A; its Arabic line box is 3
  /// taller.
  static double cancelLinkTop(TextDirection direction) =>
      direction == TextDirection.rtl ? gapRow + DabblerSpacing.space1 : gapRow;
}
