import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_scheme.dart';
import '../../../../terminal_ui/griot_type.dart';
import '../../../../terminal_ui/widgets/tty_panel.dart';

/// The log at the foot of the pipeline screen.
///
/// # Why the app keeps a visible log at all
///
/// Calls to a language model are slow, occasionally expensive and sometimes
/// wrong. A running log means the user can always answer "what did it
/// actually do, and what did it say back" without trusting a summary.
///
/// It is also the cheapest possible debugging tool: when something misfires,
/// the evidence is already on screen.
class StdoutMonitor extends StatelessWidget {
  const StdoutMonitor({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return TtyPanel(
      height: 116,
      child: lines.isEmpty
          ? Text(
              'stdout: idle',
              style: GriotType.command(context).copyWith(color: context.scheme.inkFaint),
            )
          : ListView.builder(
              padding: EdgeInsets.zero,
              // Newest line at the top. On a short panel that is the only way
              // to guarantee the most recent thing is the thing you can see.
              reverse: true,
              itemCount: lines.length,
              itemBuilder: (context, index) {
                final line = lines[lines.length - 1 - index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    line,
                    style: GriotType.command(context).copyWith(
                      // Failures are prefixed `!!` by the bloc, so the colour
                      // can be chosen here without re-deciding what went
                      // wrong.
                      color: line.startsWith('!!')
                          ? context.scheme.danger
                          : context.scheme.inkDim,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
