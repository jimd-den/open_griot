import 'package:flutter/material.dart';

import 'griot_scheme.dart';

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
  /// Builds Flutter's [ThemeData] around whichever [GriotScheme] is
  /// currently chosen. This function is the one seam where a scheme stops
  /// being nine colours in a settings screen and becomes the thing every
  /// widget in the tree actually draws with — by riding along inside
  /// [ThemeData.extensions], where [GriotScheme.of] later finds it.
  static ThemeData build(GriotScheme scheme) {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: scheme.screen,
      canvasColor: scheme.screen,

      // No ripple, no highlight, no hover glow. A hardware button either is
      // pressed or is not; it does not animate its feelings about it.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,

      colorScheme: base.colorScheme.copyWith(
        surface: scheme.surface,
        primary: scheme.ink,
        secondary: scheme.programmable,
        error: scheme.danger,
      ),

      textSelectionTheme: TextSelectionThemeData(
        // The caret is red because it is the one live, moving thing on an
        // otherwise frozen screen.
        cursorColor: scheme.danger,
        selectionColor: scheme.programmable.withValues(alpha: 0.2),
        selectionHandleColor: scheme.programmable,
      ),

      // Scrollbars stay permanently visible. On a page of undifferentiated
      // monospace, the bar is the only clue about how much text there is.
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all(true),
        thickness: WidgetStateProperty.all(6),
        radius: Radius.zero,
        thumbColor: WidgetStateProperty.all(scheme.inkFaint),
        trackColor: WidgetStateProperty.all(scheme.rule),
      ),

      textTheme: base.textTheme.apply(fontFamily: 'monospace'),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'monospace'),

      // This is the one line that makes `context.scheme` work anywhere below
      // this theme in the tree.
      extensions: [scheme],
    );
  }

  /// Shared spacing steps, so that margins across unrelated screens land on
  /// the same invisible grid instead of being guessed one widget at a time.
  static const double gutter = 20;
  static const double gapTight = 8;
  static const double gap = 16;
  static const double gapWide = 32;
}
