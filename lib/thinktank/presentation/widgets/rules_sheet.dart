import 'package:flutter/material.dart';

import '../../../foundation/scheme/scheme_policy.dart';
import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';

/// The policy engine's own verdicts, rendered directly — never a
/// hand-written summary of what the rules say. What this shows and what the
/// redactor enforces cannot drift apart, because they are the same source.
class RulesSheet extends StatelessWidget {
  const RulesSheet({super.key, required this.rulings});

  final List<PolicyRuling> rulings;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return Container(
      padding: const EdgeInsets.all(GriotTheme.gutter),
      color: scheme.screen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const TtySectionLabel(label: 'M10 POLICY // WHAT THE PANEL MAY DO'),
          const SizedBox(height: GriotTheme.gap),
          for (final ruling in rulings)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ruling.allowed ? 'ALLOW' : 'DENY ',
                    style: GriotType.action(context).copyWith(
                      color: ruling.allowed ? scheme.resolved : scheme.danger,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ruling.action, style: GriotType.entry(context)),
                        Text(ruling.reason, style: GriotType.entryMeta(context)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
