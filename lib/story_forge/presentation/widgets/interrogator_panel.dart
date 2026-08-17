import 'package:flutter/widgets.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_panel.dart';
import '../../domain/entities/provocation.dart';
import '../../domain/policy/policy_verdict.dart';

/// Where the interrogator's questions land.
///
/// The panel is bordered in the danger colour, like the key panel — this is
/// the one region of the screen whose contents did not come from the writer,
/// and it is marked as such.
class InterrogatorPanel extends StatelessWidget {
  const InterrogatorPanel({
    super.key,
    required this.provocations,
    required this.verdict,
    required this.refusedCount,
    required this.busy,
  });

  final List<Provocation> provocations;
  final PolicyVerdict? verdict;
  final int refusedCount;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return TtyPanel(
      borderColor: scheme.danger,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            Text(
              'INTERROGATING…',
              style: GriotType.sectionLabel(context)
                  .copyWith(color: scheme.danger),
            )
          else if (provocations.isEmpty)
            Text(
              'NO PROVOCATIONS YET.\nWRITE SOMETHING, THEN BREAK BLOCK.',
              style: GriotType.sectionLabel(context)
                  .copyWith(color: scheme.inkFaint, height: 1.9),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: provocations.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final provocation = provocations[index];
                  return RichText(
                    text: TextSpan(
                      style: GriotType.command(context),
                      children: [
                        TextSpan(
                          text: '[${provocation.tag}] ',
                          style: GriotType.command(context)
                              .copyWith(color: scheme.danger),
                        ),
                        TextSpan(text: provocation.text),
                      ],
                    ),
                  );
                },
              ),
            ),
          if (refusedCount > 0) ...[
            const SizedBox(height: 10),
            Text(
              'POLICY REFUSED $refusedCount PROSE LINE'
              '${refusedCount == 1 ? '' : 'S'}.',
              style: GriotType.sectionLabel(context)
                  .copyWith(color: scheme.danger),
            ),
          ],
          if (verdict != null) ...[
            const SizedBox(height: 6),
            Text(
              verdict!.reason.toUpperCase(),
              style: GriotType.sectionLabel(context)
                  .copyWith(color: scheme.inkFaint),
            ),
          ],
        ],
      ),
    );
  }
}
