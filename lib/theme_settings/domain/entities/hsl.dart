/// A colour, expressed the way a person picks one — a position on a colour
/// wheel, how vivid, how bright — rather than as red, green and blue amounts.
///
/// # Why the "smart" part of the theme engine needs this
///
/// Red, green and blue don't have a "make this darker" knob; darkening a
/// colour means shrinking all three numbers by different, unintuitive
/// amounts depending on the hue. Hue/saturation/lightness does have that
/// knob — [lightness] alone controls it — which is what lets one seed colour
/// become nine coherent roles by nothing more than sliding that one number to
/// nine different heights.
///
/// This is deliberately hand-rolled rather than reaching for `dart:ui`'s
/// `HSLColor`: that type lives in the Flutter engine, and the whole point of
/// the domain layer is that it does not know Flutter exists. A palette is a
/// product idea, not a widget.
class Hsl {
  const Hsl({required this.hue, required this.saturation, required this.lightness});

  /// Degrees around the colour wheel, 0–360. 0 and 360 are the same red;
  /// callers are free to pass values outside that range and have them wrap.
  final double hue;

  /// How vivid the colour is, 0 (grey) to 1 (fully saturated).
  final double saturation;

  /// How close to black (0) or white (1) the colour is. 0.5 is the purest
  /// version of the hue; moving either direction from there is what mixes in
  /// black or white.
  final double lightness;

  static double _wrapHue(double hue) => ((hue % 360) + 360) % 360;
  static double _clampUnit(double value) => value < 0 ? 0 : (value > 1 ? 1 : value);

  Hsl withLightness(double newLightness) =>
      Hsl(hue: hue, saturation: saturation, lightness: _clampUnit(newLightness));

  Hsl withSaturation(double newSaturation) =>
      Hsl(hue: hue, saturation: _clampUnit(newSaturation), lightness: lightness);

  /// Moves to a different point on the wheel, keeping vividness and
  /// brightness. Used to place the "programmable" accent at a deliberate
  /// distance from the seed hue, so it reads as a companion colour rather
  /// than a duplicate of the ink.
  Hsl rotated(double degrees) =>
      Hsl(hue: _wrapHue(hue + degrees), saturation: saturation, lightness: lightness);

  /// Packs this colour into the same `0xAARRGGBB` shape every other colour in
  /// the app is stored as, opaque.
  ///
  /// # Why the algebra looks the way it does
  ///
  /// This is the standard HSL-to-RGB conversion: find how far the middle
  /// component has to swing away from mid-grey to reach the requested
  /// saturation, then read off where each of red/green/blue falls on that
  /// swing depending on which sixth of the colour wheel the hue sits in.
  /// There is no shortcut that stays readable; the six-way split *is* the
  /// readable form.
  int toArgb() {
    final h = _wrapHue(hue) / 60;
    final c = (1 - (2 * lightness - 1).abs()) * saturation;
    final x = c * (1 - (h % 2 - 1).abs());
    final m = lightness - c / 2;

    final (double r, double g, double b) = switch (h.floor()) {
      0 => (c, x, 0.0),
      1 => (x, c, 0.0),
      2 => (0.0, c, x),
      3 => (0.0, x, c),
      4 => (x, 0.0, c),
      _ => (c, 0.0, x),
    };

    int channel(double value) => (((value + m) * 255).round()).clamp(0, 255);

    return 0xFF000000 | (channel(r) << 16) | (channel(g) << 8) | channel(b);
  }
}
