import 'package:flutter/material.dart';

import 'griot_palette.dart';

/// # Why this file exists
///
/// Flutter arrives with opinions: rounded corners, ripples that bloom under
/// your thumb, soft shadows, a splash of brand colour. Those opinions are
/// good defaults for a friendly app and completely wrong for a machine.
///
/// This theme is mostly a list of refusals. Turning the defaults off *once*,
/// centrally, is what stops every individual widget from having to remember
/// to look severe.
abstract final class GriotTheme {
  static ThemeData build() {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: GriotPalette.screen,
      canvasColor: GriotPalette.screen,

      // No ripple, no highlight, no hover glow. A hardware button either is
      // pressed or is not; it does not animate its feelings about it.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,

      colorScheme: base.colorScheme.copyWith(
        surface: GriotPalette.surface,
        primary: GriotPalette.ink,
        secondary: GriotPalette.programmable,
        error: GriotPalette.danger,
      ),

      textSelectionTheme: const TextSelectionThemeData(
        // The caret is red because it is the one live, moving thing on an
        // otherwise frozen screen.
        cursorColor: GriotPalette.danger,
        selectionColor: Color(0x337B4FE0),
        selectionHandleColor: GriotPalette.programmable,
      ),

      // Scrollbars stay permanently visible. On a page of undifferentiated
      // monospace, the bar is the only clue about how much text there is.
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all(true),
        thickness: WidgetStateProperty.all(6),
        radius: Radius.zero,
        thumbColor: WidgetStateProperty.all(GriotPalette.inkFaint),
        trackColor: WidgetStateProperty.all(GriotPalette.rule),
      ),

      textTheme: base.textTheme.apply(fontFamily: 'monospace'),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'monospace'),
    );
  }

  /// Shared spacing steps, so that margins across unrelated screens land on
  /// the same invisible grid instead of being guessed one widget at a time.
  static const double gutter = 20;
  static const double gapTight = 8;
  static const double gap = 16;
  static const double gapWide = 32;
}
