import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/theme_settings/domain/entities/hsl.dart';
import 'package:open_griot/theme_settings/domain/usecases/generate_scheme_from_hue.dart';
import 'package:open_griot/theme_settings/domain/usecases/list_preset_schemes.dart';

/// # Why the colour engine gets tested this hard
///
/// Nothing checks a generated scheme's *taste* — that is a judgement call,
/// not a fact. What these tests hold the line on are the promises the rest
/// of the app is quietly relying on: that danger always means danger, that
/// the background never turns pale enough to swallow the text sitting on
/// it, and that asking twice gets the same answer.
void main() {
  group('Hsl.toArgb', () {
    test('renders the primaries correctly', () {
      expect(const Hsl(hue: 0, saturation: 1, lightness: 0.5).toArgb(), 0xFFFF0000);
      expect(const Hsl(hue: 120, saturation: 1, lightness: 0.5).toArgb(), 0xFF00FF00);
      expect(const Hsl(hue: 240, saturation: 1, lightness: 0.5).toArgb(), 0xFF0000FF);
    });

    test('zero saturation is always grey, regardless of hue', () {
      final white = const Hsl(hue: 200, saturation: 0, lightness: 1).toArgb();
      expect(white, 0xFFFFFFFF);

      final black = const Hsl(hue: 90, saturation: 0, lightness: 0).toArgb();
      expect(black, 0xFF000000);
    });

    test('wraps hues outside 0..360 the same as their equivalent inside it', () {
      const inside = Hsl(hue: 40, saturation: 0.6, lightness: 0.5);
      const wrappedUp = Hsl(hue: 400, saturation: 0.6, lightness: 0.5);
      const wrappedDown = Hsl(hue: -320, saturation: 0.6, lightness: 0.5);

      expect(wrappedUp.toArgb(), inside.toArgb());
      expect(wrappedDown.toArgb(), inside.toArgb());
    });
  });

  group('GenerateSchemeFromHue', () {
    /// A rough stand-in for perceived brightness, close enough to order
    /// colours by how light they read on screen without pulling in a real
    /// colour-science library for a test.
    int luminance(int argb) {
      final r = (argb >> 16) & 0xFF;
      final g = (argb >> 8) & 0xFF;
      final b = argb & 0xFF;
      return (r * 299 + g * 587 + b * 114) ~/ 1000;
    }

    test('danger stays pure alarm red no matter the seed hue', () {
      for (final hue in [0.0, 60.0, 180.0, 275.0, 359.0]) {
        final scheme = GenerateSchemeFromHue.generate(hue);
        expect(scheme.danger, 0xFFE33A3A, reason: 'seed hue $hue');
      }
    });

    test('inkBright is always pure white, never tinted by the seed', () {
      final scheme = GenerateSchemeFromHue.generate(275);
      expect(scheme.inkBright, 0xFFFFFFFF);
    });

    test('every role gets steadily brighter, screen to inkBright', () {
      final scheme = GenerateSchemeFromHue.generate(138);
      final ladder = [
        scheme.screen,
        scheme.surface,
        scheme.rule,
        scheme.inkFaint,
        scheme.inkDim,
        scheme.ink,
        scheme.inkBright,
      ];

      for (var i = 1; i < ladder.length; i++) {
        expect(
          luminance(ladder[i]),
          greaterThan(luminance(ladder[i - 1])),
          reason: 'step $i should be brighter than step ${i - 1}',
        );
      }
    });

    test('the same hue always generates the same scheme', () {
      final a = GenerateSchemeFromHue.generate(210);
      final b = GenerateSchemeFromHue.generate(210);
      expect(a, b);
    });

    test('different hues produce a visibly different ink colour', () {
      final green = GenerateSchemeFromHue.generate(120);
      final amber = GenerateSchemeFromHue.generate(40);
      expect(green.ink, isNot(amber.ink));
    });

    test('remembers the seed hue it was generated from, for the slider', () {
      final scheme = GenerateSchemeFromHue.generate(77);
      expect(scheme.seedHue, 77);
      expect(scheme.isCustom, isTrue);
    });
  });

  group('ListPresetSchemes', () {
    test('every preset has a unique id', () {
      final ids = ListPresetSchemes.all.map((s) => s.id).toSet();
      expect(ids, hasLength(ListPresetSchemes.all.length));
    });

    test('FAMICOM is first and matches the app\'s original identity', () {
      expect(ListPresetSchemes.all.first.id, 'famicom');
      expect(ListPresetSchemes.famicom.screen, 0xFF050505);
      expect(ListPresetSchemes.famicom.danger, 0xFFE33A3A);
      expect(ListPresetSchemes.famicom.programmable, 0xFF7B4FE0);
    });

    test('the phosphor presets are none of them marked custom', () {
      for (final preset in ListPresetSchemes.all) {
        expect(preset.isCustom, isFalse, reason: preset.id);
      }
    });
  });
}
