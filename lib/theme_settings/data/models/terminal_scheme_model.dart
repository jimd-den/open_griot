import '../../domain/entities/terminal_scheme.dart';

/// The on-disk shape of a chosen scheme.
///
/// # Why the whole palette is stored, not just an id
///
/// A preset's id is enough to look its colours back up in the catalog — but
/// a custom, hue-generated scheme has no catalog entry to look up; its
/// colours *are* the choice. Storing all nine values uniformly, whichever
/// kind was picked, means loading never has to branch on which kind it is.
class TerminalSchemeModel {
  const TerminalSchemeModel({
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

  final String id;
  final String name;
  final int screen, surface, ink, inkBright, inkDim, inkFaint, rule, danger, programmable;
  final double? seedHue;

  factory TerminalSchemeModel.fromEntity(TerminalScheme scheme) =>
      TerminalSchemeModel(
        id: scheme.id,
        name: scheme.name,
        screen: scheme.screen,
        surface: scheme.surface,
        ink: scheme.ink,
        inkBright: scheme.inkBright,
        inkDim: scheme.inkDim,
        inkFaint: scheme.inkFaint,
        rule: scheme.rule,
        danger: scheme.danger,
        programmable: scheme.programmable,
        seedHue: scheme.seedHue,
      );

  factory TerminalSchemeModel.fromJson(Map<String, dynamic> json) =>
      TerminalSchemeModel(
        id: json['id'] as String,
        name: json['name'] as String,
        screen: json['screen'] as int,
        surface: json['surface'] as int,
        ink: json['ink'] as int,
        inkBright: json['inkBright'] as int,
        inkDim: json['inkDim'] as int,
        inkFaint: json['inkFaint'] as int,
        rule: json['rule'] as int,
        danger: json['danger'] as int,
        programmable: json['programmable'] as int,
        seedHue: (json['seedHue'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'screen': screen,
        'surface': surface,
        'ink': ink,
        'inkBright': inkBright,
        'inkDim': inkDim,
        'inkFaint': inkFaint,
        'rule': rule,
        'danger': danger,
        'programmable': programmable,
        if (seedHue != null) 'seedHue': seedHue,
      };

  TerminalScheme toEntity() => TerminalScheme(
        id: id,
        name: name,
        screen: screen,
        surface: surface,
        ink: ink,
        inkBright: inkBright,
        inkDim: inkDim,
        inkFaint: inkFaint,
        rule: rule,
        danger: danger,
        programmable: programmable,
        seedHue: seedHue,
      );
}
