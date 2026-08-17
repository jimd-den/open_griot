import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/terminal_scheme.dart';
import 'generate_scheme_from_hue.dart';

/// Every scheme GRIOT offers out of the box.
///
/// # Two different kinds of "built in"
///
/// The single-colour phosphor looks — green, amber, cyan, the Matrix — are
/// not hand-picked palettes at all. They are the exact same colour engine a
/// person drives with the hue slider, called here with a handful of
/// well-known angles instead of a finger. Nothing about them is special-cased
/// on the way in.
///
/// The named "designer" schemes — Dracula, Nord, Solarized, Gruvbox,
/// Monokai — are the opposite: real, well-known palettes with backgrounds
/// and foregrounds that don't sit on a single hue at all, so they are written
/// out by hand, role by role, the way GRIOT's own original FAMICOM look is.
final class ListPresetSchemes implements UseCase<List<TerminalScheme>, NoInput> {
  const ListPresetSchemes();

  @override
  Future<Result<List<TerminalScheme>>> call(NoInput input) async =>
      Ok(all);

  /// GRIOT's original identity — the exact values GRIOT shipped with before
  /// a theme system existed. Kept as the default so nobody who already knows
  /// the app finds it looking like somewhere else on first launch.
  static const TerminalScheme famicom = TerminalScheme(
    id: 'famicom',
    name: 'FAMICOM',
    screen: 0xFF050505,
    surface: 0xFF0D0D0D,
    ink: 0xFFE8E8E8,
    inkBright: 0xFFFFFFFF,
    inkDim: 0xFF6E6E6E,
    inkFaint: 0xFF3A3A3A,
    rule: 0xFF1F1F1F,
    danger: 0xFFE33A3A,
    programmable: 0xFF7B4FE0,
  );

  static TerminalScheme _phosphor(String id, String name, double hue) =>
      GenerateSchemeFromHue.generate(hue)._namedAs(id, name);

  static final TerminalScheme greenPhosphor =
      _phosphor('green_phosphor', 'GREEN PHOSPHOR', 138);
  static final TerminalScheme amberPhosphor =
      _phosphor('amber_phosphor', 'AMBER PHOSPHOR', 38);
  static final TerminalScheme ibm5153 =
      _phosphor('ibm_5153', 'IBM 5153 CYAN', 190);
  static final TerminalScheme matrix =
      _phosphor('matrix', 'MATRIX', 122);

  /// https://ethanschoonover.com/solarized/ — the canonical dark values.
  static const TerminalScheme solarizedDark = TerminalScheme(
    id: 'solarized_dark',
    name: 'SOLARIZED DARK',
    screen: 0xFF002B36,
    surface: 0xFF073642,
    ink: 0xFF93A1A1,
    inkBright: 0xFFFDF6E3,
    inkDim: 0xFF657B83,
    inkFaint: 0xFF586E75,
    rule: 0xFF073642,
    danger: 0xFFDC322F,
    programmable: 0xFF6C71C4,
  );

  /// https://draculatheme.com/contribute — the published palette.
  static const TerminalScheme dracula = TerminalScheme(
    id: 'dracula',
    name: 'DRACULA',
    screen: 0xFF191A21,
    surface: 0xFF282A36,
    ink: 0xFFF8F8F2,
    inkBright: 0xFFFFFFFF,
    inkDim: 0xFF6272A4,
    inkFaint: 0xFF44475A,
    rule: 0xFF44475A,
    danger: 0xFFFF5555,
    programmable: 0xFFBD93F9,
  );

  /// https://www.nordtheme.com/docs/colors-and-palettes
  static const TerminalScheme nord = TerminalScheme(
    id: 'nord',
    name: 'NORD',
    screen: 0xFF2E3440,
    surface: 0xFF3B4252,
    ink: 0xFFE5E9F0,
    inkBright: 0xFFECEFF4,
    inkDim: 0xFF81A1C1,
    inkFaint: 0xFF4C566A,
    rule: 0xFF434C5E,
    danger: 0xFFBF616A,
    programmable: 0xFFB48EAD,
  );

  /// https://github.com/morhetz/gruvbox — dark, hard contrast.
  static const TerminalScheme gruvboxDark = TerminalScheme(
    id: 'gruvbox_dark',
    name: 'GRUVBOX DARK',
    screen: 0xFF1D2021,
    surface: 0xFF282828,
    ink: 0xFFEBDBB2,
    inkBright: 0xFFFBF1C7,
    inkDim: 0xFFA89984,
    inkFaint: 0xFF504945,
    rule: 0xFF3C3836,
    danger: 0xFFFB4934,
    programmable: 0xFFD3869B,
  );

  /// Monokai as shipped with Sublime Text.
  static const TerminalScheme monokai = TerminalScheme(
    id: 'monokai',
    name: 'MONOKAI',
    screen: 0xFF1B1B14,
    surface: 0xFF272822,
    ink: 0xFFF8F8F2,
    inkBright: 0xFFFFFFFF,
    inkDim: 0xFF75715E,
    inkFaint: 0xFF49483E,
    rule: 0xFF49483E,
    danger: 0xFFF92672,
    programmable: 0xFFAE81FF,
  );

  static final List<TerminalScheme> all = [
    famicom,
    greenPhosphor,
    amberPhosphor,
    ibm5153,
    matrix,
    solarizedDark,
    dracula,
    nord,
    gruvboxDark,
    monokai,
  ];
}

extension on TerminalScheme {
  TerminalScheme _namedAs(String id, String name) => TerminalScheme(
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
        // The stored seed hue belongs to the custom slot alone. A preset's
        // hue is a fact about how it was generated, not something a user is
        // ever mid-way through choosing.
        seedHue: null,
      );
}
