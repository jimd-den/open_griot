import 'package:flutter/material.dart';

import 'griot_palette.dart';

/// The colours the whole terminal draws itself from.
///
/// The first nine slots are structural — every scheme, including one the user
/// generated from a single hue, must define them. The last four are
/// *semantic*: green means resolved, purple means ensemble, amber means the
/// user's own voice. The SRD fixes those meanings for the product, not for a
/// theme, so they default rather than being asked for: a custom scheme built
/// from one hue changes the terminal, it does not change what green means.
@immutable
class GriotScheme extends ThemeExtension<GriotScheme> {
  const GriotScheme({
    required this.screen,
    required this.surface,
    required this.ink,
    required this.inkBright,
    required this.inkDim,
    required this.inkFaint,
    required this.rule,
    required this.danger,
    required this.programmable,
    this.resolved = GriotPalette.resolved,
    this.ensemble = GriotPalette.ensemble,
    this.mainframe = GriotPalette.mainframe,
    this.highlight = GriotPalette.highlight,
  });

  final Color screen;
  final Color surface;
  final Color ink;
  final Color inkBright;
  final Color inkDim;
  final Color inkFaint;
  final Color rule;
  final Color danger;
  final Color programmable;

  /// Resolved entity links and context pins.
  final Color resolved;

  /// Multi-agent surfaces: the thinktank and its turns.
  final Color ensemble;

  /// The user's own voice — queries and solo mainframe actions.
  final Color mainframe;

  /// Document titles and in-page highlights.
  final Color highlight;

  static const GriotScheme famicom = GriotScheme(
    screen: GriotPalette.screen,
    surface: GriotPalette.surface,
    ink: GriotPalette.ink,
    inkBright: GriotPalette.inkBright,
    inkDim: GriotPalette.inkDim,
    inkFaint: GriotPalette.inkFaint,
    rule: GriotPalette.rule,
    danger: GriotPalette.danger,
    programmable: GriotPalette.programmable,
    resolved: GriotPalette.resolved,
    ensemble: GriotPalette.ensemble,
    mainframe: GriotPalette.mainframe,
    highlight: GriotPalette.highlight,
  );

  static GriotScheme of(BuildContext context) =>
      Theme.of(context).extension<GriotScheme>() ?? famicom;

  @override
  GriotScheme copyWith({
    Color? screen,
    Color? surface,
    Color? ink,
    Color? inkBright,
    Color? inkDim,
    Color? inkFaint,
    Color? rule,
    Color? danger,
    Color? programmable,
    Color? resolved,
    Color? ensemble,
    Color? mainframe,
    Color? highlight,
  }) =>
      GriotScheme(
        screen: screen ?? this.screen,
        surface: surface ?? this.surface,
        ink: ink ?? this.ink,
        inkBright: inkBright ?? this.inkBright,
        inkDim: inkDim ?? this.inkDim,
        inkFaint: inkFaint ?? this.inkFaint,
        rule: rule ?? this.rule,
        danger: danger ?? this.danger,
        programmable: programmable ?? this.programmable,
        resolved: resolved ?? this.resolved,
        ensemble: ensemble ?? this.ensemble,
        mainframe: mainframe ?? this.mainframe,
        highlight: highlight ?? this.highlight,
      );

  @override
  GriotScheme lerp(ThemeExtension<GriotScheme>? other, double t) =>
      other is GriotScheme && t >= 0.5 ? other : this;
}

extension GriotSchemeContext on BuildContext {
  GriotScheme get scheme => GriotScheme.of(this);
}
