import 'package:equatable/equatable.dart';

/// Every colour role GRIOT draws with, as plain numbers.
///
/// # Why this is nine integers and not nine `Color`s
///
/// `Color` lives in `dart:ui`, which is Flutter's, not plain Dart's. Keeping
/// colour as `0xAARRGGBB` integers here means the domain layer — the part of
/// the app that decides what a "theme" even is — never has to import Flutter
/// to do it. The translation into something a widget can paint with happens
/// once, at the boundary, in `terminal_ui/griot_scheme.dart`.
///
/// The nine roles are exactly [GriotScheme]'s: this is the same idea in two
/// layers, one that can be persisted and reasoned about, one that can be
/// painted.
class TerminalScheme extends Equatable {
  const TerminalScheme({
    required this.id,
    required this.name,
    required this.screen,
    required this.surface,
    required this.ink,
    required this.inkBright,
    required this.inkDim,
    required this.inkFaint,
    required this.rule,
    required this.danger,
    required this.programmable,
    this.seedHue,
  });

  /// A stable handle used to persist and re-select this scheme —
  /// `famicom`, `dracula`, `custom`.
  final String id;

  /// What is printed on the swatch in settings — `GREEN PHOSPHOR`.
  final String name;

  final int screen;
  final int surface;
  final int ink;
  final int inkBright;
  final int inkDim;
  final int inkFaint;
  final int rule;
  final int danger;
  final int programmable;

  /// The single number the colour engine was given to generate this scheme,
  /// remembered only so the hue slider in settings can reopen at the spot it
  /// was left — not used for anything about how the scheme actually looks.
  /// Hand-authored schemes (Dracula, Nord…) simply have none.
  final double? seedHue;

  bool get isCustom => id == 'custom';

  @override
  List<Object?> get props => [
        id,
        name,
        screen,
        surface,
        ink,
        inkBright,
        inkDim,
        inkFaint,
        rule,
        danger,
        programmable,
        seedHue,
      ];
}
