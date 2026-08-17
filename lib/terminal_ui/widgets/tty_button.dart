import 'package:flutter/widgets.dart';

import '../griot_scheme.dart';
import '../griot_type.dart';

/// A full-width command bar — the app's equivalent of pressing Enter.
///
/// # Why it looks like a hardware switch
///
/// The outline is a hairline rectangle with square corners and no fill. It
/// does not glow, lift or ripple. The only feedback is the border and label
/// snapping to full brightness the instant your finger lands, which is how a
/// physical switch behaves: no easing, no opinion, just contact.
class TtyButton extends StatefulWidget {
  const TtyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.accent,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onPressed;

  /// Red for pipeline runs, purple for the user's own scripts. The accent is
  /// how the user tells at a glance whose machinery they are about to start.
  ///
  /// Left unset, a button reaches for the current scheme's danger colour —
  /// which used to be the hard-coded default. It cannot be a compile-time
  /// default any more, because which colour that is now depends on which
  /// scheme is active, and that is only known once there is a [BuildContext]
  /// to ask.
  final Color? accent;

  final bool enabled;

  @override
  State<TtyButton> createState() => _TtyButtonState();
}

class _TtyButtonState extends State<TtyButton> {
  bool _held = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    // A disabled command is not hidden — it stays legible but drained of
    // colour, so the user can see the capability exists and reason about why
    // it is currently out of reach.
    final accent = widget.enabled
        ? (widget.accent ?? scheme.danger)
        : scheme.inkFaint;

    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _held = true) : null,
      onTapCancel: () => setState(() => _held = false),
      onTap: widget.enabled
          ? () {
              setState(() => _held = false);
              widget.onPressed();
            }
          : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          border: Border.all(color: accent),
          color: _held ? accent.withValues(alpha: 0.14) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          widget.label,
          style: GriotType.action(context).copyWith(
            color: widget.enabled ? accent : scheme.inkFaint,
          ),
        ),
      ),
    );
  }
}
