import 'package:flutter/widgets.dart';

import '../griot_scheme.dart';
import '../griot_type.dart';
import 'tty_rule.dart';

/// The strip of machine state pinned to the top of every screen.
///
/// # Why every screen wears one
///
/// Real terminals never hide their state. Keeping the same strip in the same
/// place on every screen means the user always knows three things without
/// looking for them: where they are, whether the app is busy, and that the
/// app is still alive. It is the app's pulse.
class TtyStatusBar extends StatelessWidget {
  const TtyStatusBar({
    super.key,
    required this.location,
    required this.stateLabel,
    required this.stateValue,
    this.live = false,
  });

  /// Where the user is, in path-like terms — `OS_1980`, `SCHEME_REPL`.
  final String location;

  /// What kind of state is being reported — `BUFFER`, `EVAL`.
  final String stateLabel;

  /// The state itself — `READY`, `LIVE`, `PIPING`.
  final String stateValue;

  /// When true the leading square turns red and the state reads as urgent.
  /// Reserved for genuinely running work, so that red never cries wolf.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final accent = live ? context.scheme.danger : context.scheme.inkFaint;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          child: Row(
            children: [
              // The indicator lamp. Square, because nothing here is round.
              Container(width: 6, height: 6, color: accent),
              const SizedBox(width: 8),
              Text('GRIOT /', style: GriotType.status(context)),
              const SizedBox(width: 8),
              Text(
                location,
                style: GriotType.status(context).copyWith(color: context.scheme.ink),
              ),
              const Spacer(),
              Text(stateLabel, style: GriotType.status(context)),
              const SizedBox(width: 6),
              Text(
                stateValue,
                style: GriotType.status(context).copyWith(
                  color: live ? context.scheme.danger : context.scheme.ink,
                ),
              ),
              const SizedBox(width: 12),
              Text('TTY 01', style: GriotType.status(context)),
            ],
          ),
        ),
        const TtyRule(),
      ],
    );
  }
}
