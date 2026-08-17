import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';

/// A strip of every hue on the colour wheel, with a marker showing which one
/// is currently feeding the engine. Drag anywhere on it to pick a new one.
///
/// # Why this is a plain rainbow, not a preview of the actual scheme
///
/// The strip's own colours are decoration — a map of *where* you are on the
/// wheel, painted at a fixed, legible saturation so the gradient itself
/// never gets muddy. What choosing a hue actually produces is shown
/// separately, in the swatch chips above it, which are the real output of
/// [GenerateSchemeFromHue]. Conflating the two would make the strip harder
/// to read and wouldn't make the engine any more honest about what it does.
class HueEngineSlider extends StatelessWidget {
  const HueEngineSlider({super.key, required this.hue, required this.onChanged});

  final double hue;
  final ValueChanged<double> onChanged;

  static const double _height = 40;

  void _reportFromLocalDx(double dx, double width) {
    final fraction = (dx / width).clamp(0.0, 1.0);
    onChanged(fraction * 360);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        void handle(Offset localPosition) =>
            _reportFromLocalDx(localPosition.dx, width);

        return GestureDetector(
          onTapDown: (details) => handle(details.localPosition),
          onHorizontalDragUpdate: (details) => handle(details.localPosition),
          child: Container(
            height: _height,
            decoration: BoxDecoration(
              border: Border.all(color: scheme.rule),
              gradient: LinearGradient(
                colors: [
                  for (var degrees = 0; degrees <= 360; degrees += 30)
                    HSLColor.fromAHSL(1, degrees % 360, 0.55, 0.55).toColor(),
                ],
              ),
            ),
            child: Align(
              // Maps 0–360 onto Align's -1..1 axis, so the marker tracks the
              // gradient beneath it exactly rather than approximately.
              alignment: Alignment((hue / 360) * 2 - 1, 0),
              child: Container(
                width: 3,
                height: _height,
                color: scheme.inkBright,
              ),
            ),
          ),
        );
      },
    );
  }
}
