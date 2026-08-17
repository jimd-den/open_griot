import 'package:flutter/painting.dart';

/// # Why this file exists
///
/// The look of GRIOT is a rule, not a mood: a black screen, one family of
/// greys, and two accents used sparingly enough that they still mean
/// something. Red marks danger and live state. Purple marks the user's own
/// programmable surface.
///
/// Naming colours after their *job* rather than their hue is what keeps that
/// rule enforceable. A widget asking for `danger` cannot quietly drift into
/// being decorative pink, and the day the accent changes, it changes once.
///
/// These particular values are GRIOT's original look — the "FAMICOM" scheme
/// — and now serve a second purpose: they are [GriotScheme.famicom], the
/// colours the app draws with for the one frame before a saved preference has
/// been read from disk. See `griot_scheme.dart` for how a widget actually
/// asks what colour something is at runtime.
abstract final class GriotPalette {
  /// The void behind everything. Not quite pure black, so that panels sitting
  /// on top can still be distinguished by a hair of contrast.
  static const Color screen = Color(0xFF050505);

  /// The face of a panel — a raised surface, one step out of the void.
  static const Color surface = Color(0xFF0D0D0D);

  /// Text you are meant to read.
  static const Color ink = Color(0xFFE8E8E8);

  /// The brightest possible mark, reserved for the single thing on screen
  /// that matters most right now.
  static const Color inkBright = Color(0xFFFFFFFF);

  /// Labels, counts, captions — present, but stepping out of the way.
  static const Color inkDim = Color(0xFF6E6E6E);

  /// Barely-there text: hints, placeholders, things that are switched off.
  static const Color inkFaint = Color(0xFF3A3A3A);

  /// Hairlines. The whole layout is held together by rules rather than boxes,
  /// which is why this colour carries so much of the design.
  static const Color rule = Color(0xFF1F1F1F);

  /// Recording, running, destructive, live. Red is a promise that something
  /// is actually happening.
  static const Color danger = Color(0xFFE33A3A);

  /// The user's own territory: the pipe they assembled, the script they
  /// wrote. Purple appears only around things the user authored.
  static const Color programmable = Color(0xFF7B4FE0);

  /// Semantic accents from the SRD palette. These name *meanings*, not hues:
  /// a resolved link is green wherever it appears, an ensemble surface is
  /// purple wherever it appears.

  /// Resolved entity links and context pins.
  static const Color resolved = Color(0xFF55EFC4);

  /// Multi-agent surfaces — the thinktank and everything it produces.
  static const Color ensemble = Color(0xFF9B59B6);

  /// The user's own voice: queries, solo mainframe actions.
  static const Color mainframe = Color(0xFFFF9F43);

  /// Titles and highlights inside a document.
  static const Color highlight = Color(0xFFFECA57);
}
