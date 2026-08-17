import 'package:flutter/widgets.dart';

import '../griot_scheme.dart';

/// The solid white square with a black `+`, parked in the bottom corner.
///
/// # Why the one bright object on the screen is this
///
/// Everything else on the index is grey text on black. This square is the
/// only filled shape and the only pure white, which makes it impossible to
/// miss without a single word of instruction.
///
/// That weight is spent on "create" deliberately: on an empty notebook it is
/// the only action that leads anywhere.
class TtyAddButton extends StatelessWidget {
  const TtyAddButton({super.key, required this.onPressed, this.size = 54});

  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        color: context.scheme.inkBright,
        alignment: Alignment.center,
        child: Text(
          '+',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: size * 0.44,
            height: 1,
            color: context.scheme.screen,
            fontWeight: FontWeight.w300,
          ),
        ),
      ),
    );
  }
}
