import 'package:flutter/painting.dart';

import 'griot_palette.dart';

/// # Why this file exists
///
/// Everything here is monospaced, because a terminal's authority comes from
/// the grid: columns line up, numbers stack, nothing reflows unexpectedly.
///
/// The app ships no font files. It asks the operating system for whichever
/// fixed-width face it already has, which keeps the download small and makes
/// the app look native to the device rather than costumed.
abstract final class GriotType {
  static const String _face = 'monospace';
  static const List<String> _fallbacks = <String>[
    'Roboto Mono',
    'Menlo',
    'Courier New',
  ];

  static TextStyle _mono({
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w400,
    double tracking = 0,
    double height = 1.4,
  }) =>
      TextStyle(
        fontFamily: _face,
        fontFamilyFallback: _fallbacks,
        fontSize: size,
        color: color,
        fontWeight: weight,
        letterSpacing: tracking,
        height: height,
      );

  /// The thin line of machine state along the top of every screen.
  static TextStyle get status =>
      _mono(size: 9, color: GriotPalette.inkDim, tracking: 1.6);

  /// The name of the place you are in. Oversized on purpose: it is the only
  /// piece of drama the design allows itself.
  static TextStyle get display => _mono(
        size: 40,
        color: GriotPalette.inkBright,
        weight: FontWeight.w700,
        tracking: -1,
        height: 1.05,
      );

  /// Section headings such as `01 / ARCHITECTURE`. Wide letter spacing does
  /// the work that bold type would do elsewhere.
  static TextStyle get sectionLabel =>
      _mono(size: 9, color: GriotPalette.inkDim, tracking: 2.4);

  /// A row you can act on: a folder, a buffer, a pipe stage.
  static TextStyle get entry => _mono(
        size: 13,
        color: GriotPalette.ink,
        weight: FontWeight.w500,
        tracking: 0.4,
      );

  /// The quiet number or tag riding at the end of an entry row.
  static TextStyle get entryMeta =>
      _mono(size: 9, color: GriotPalette.inkDim, tracking: 1.4);

  /// Body text inside a buffer — the notes themselves.
  static TextStyle get buffer =>
      _mono(size: 11.5, color: GriotPalette.ink, height: 1.6);

  /// Command-shaped text: pipe stages, model ids, stdout.
  static TextStyle get command =>
      _mono(size: 10.5, color: GriotPalette.ink, tracking: 0.3, height: 1.55);

  /// The label on a button, always shouted.
  static TextStyle get action => _mono(
        size: 11,
        color: GriotPalette.ink,
        weight: FontWeight.w700,
        tracking: 1.8,
      );
}
