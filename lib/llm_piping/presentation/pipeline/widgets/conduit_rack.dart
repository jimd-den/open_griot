import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_scheme.dart';
import '../../../../terminal_ui/griot_type.dart';
import '../../../domain/entities/pipe_spec.dart';

/// The three pipe stages laid out as chips separated by `|`.
///
/// # Why the command is shown as separate blocks rather than one line
///
/// A single line of text reads as a label. Three bordered blocks read as
/// three *parts*, which is the idea the app is trying to plant: the middle
/// one can be replaced, and someday so can the others.
///
/// The blocks wrap onto a second line rather than shrinking, because a
/// command that has been squeezed to fit is no longer legible as a command.
class ConduitRack extends StatelessWidget {
  const ConduitRack({super.key, required this.spec});

  final PipeSpec spec;

  @override
  Widget build(BuildContext context) {
    final tokens = spec.tokens;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < tokens.length; i++) ...[
          _Chip(
            token: tokens[i],
            // Only the middle stage is highlighted: it is the one that costs
            // money, takes time and can fail. The source and the sink are
            // local and certain.
            accent: i == 1 ? context.scheme.ink : context.scheme.inkDim,
          ),
          if (i < tokens.length - 1)
            Text(
              '|',
              style: GriotType.command(context).copyWith(color: context.scheme.danger),
            ),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.token, required this.accent});

  final String token;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: context.scheme.surface,
          border: Border.all(color: context.scheme.rule),
        ),
        child: Text(token, style: GriotType.command(context).copyWith(color: accent)),
      );
}
