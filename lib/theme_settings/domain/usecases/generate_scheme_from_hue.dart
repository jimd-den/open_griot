import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/hsl.dart';
import '../entities/terminal_scheme.dart';

/// The colour-scheme engine: one number in, a complete nine-role palette out.
///
/// # Why one seed is enough
///
/// Every classic single-colour terminal — green phosphor, amber phosphor,
/// the Matrix — is really only *one* decision: which colour the text glows.
/// Everything else about it follows the same shape every time: a screen
/// that is almost black, a family of that colour climbing from barely-there
/// to fully lit, and white reserved for the one thing that must outshine
/// everything else. That shape is fixed here as a ladder of lightness values;
/// only the hue riding on that ladder changes with the seed.
///
/// The two accents keep their separate meanings rather than following the
/// seed directly. [TerminalScheme.danger] stays pure alarm-red always — an
/// emergency colour that changed with your desktop theme would stop reading
/// as an emergency. [TerminalScheme.programmable] is deliberately placed a
/// third of the way around the wheel from the seed, so "your own territory"
/// never looks like a duplicate of the ink you are reading.
final class GenerateSchemeFromHue implements UseCase<TerminalScheme, double> {
  const GenerateSchemeFromHue();

  /// Pure alarm red. Not derived from the seed — see the class comment.
  static const int _dangerArgb = 0xFFE33A3A;

  /// How far around the wheel the "your own territory" accent sits from the
  /// seed. Close to a third of a full turn: far enough to read as a genuinely
  /// different colour, not so far that it fights the ink for attention.
  static const double _programmableOffsetDegrees = 132;

  @override
  Future<Result<TerminalScheme>> call(double seedHue) async =>
      Ok(generate(seedHue));

  /// The synchronous heart of the engine, exposed directly for the settings
  /// screen to call on every frame of a drag — a network round trip would be
  /// absurd for something that is, underneath, six multiplications.
  static TerminalScheme generate(double seedHue) {
    final base = Hsl(hue: seedHue, saturation: 0.5, lightness: 0.5);

    return TerminalScheme(
      id: 'custom',
      name: 'CUSTOM',
      seedHue: seedHue,
      // The ladder: background barely lifted off black, ink climbing toward
      // (but never reaching) pure white, each step a little more saturated
      // as it brightens — a dim glow reads as grey, a bright one reads as
      // colour, exactly like a real phosphor screen.
      screen: base.withSaturation(0.35).withLightness(0.035).toArgb(),
      surface: base.withSaturation(0.32).withLightness(0.055).toArgb(),
      rule: base.withSaturation(0.28).withLightness(0.12).toArgb(),
      inkFaint: base.withSaturation(0.22).withLightness(0.20).toArgb(),
      inkDim: base.withSaturation(0.16).withLightness(0.45).toArgb(),
      ink: base.withSaturation(0.30).withLightness(0.82).toArgb(),
      // Peak white is universal, not hue-shifted: it is the one mark every
      // scheme reserves for "this matters most," and a tinted white would
      // dull that signal.
      inkBright: const Hsl(hue: 0, saturation: 0, lightness: 1).toArgb(),
      danger: _dangerArgb,
      programmable:
          base.rotated(_programmableOffsetDegrees).withSaturation(0.55).withLightness(0.62).toArgb(),
    );
  }
}
