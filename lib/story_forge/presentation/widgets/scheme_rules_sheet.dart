import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_button.dart';
import '../../domain/policy/policy_verdict.dart';
import '../../domain/policy/story_action.dart';
import '../../domain/policy/story_policy.dart';

/// Shows the policy source, and what it currently rules on each action.
///
/// The rulings are computed live by the same evaluator the app runs — not
/// transcribed. If the source in the sheet and the behaviour of the app ever
/// disagreed, this sheet would show the disagreement rather than hide it.
Future<void> showSchemeRules(BuildContext context, StoryPolicy policy) {
  final scheme = context.scheme;

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: scheme.surface,
    barrierColor: const Color(0xCC000000),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    builder: (sheetContext) {
      final verdicts = <StoryAction, PolicyVerdict>{
        for (final action in StoryAction.values)
          action: policy.judge(action: action),
      };

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SCHEME RULES', style: GriotType.sectionLabel(sheetContext)),
              const SizedBox(height: 4),
              Text(
                'EVALUATED ON THIS DEVICE, BEFORE AND AFTER EVERY REQUEST.',
                style: GriotType.sectionLabel(sheetContext)
                    .copyWith(color: scheme.inkFaint),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration:
                            BoxDecoration(border: Border.all(color: scheme.rule)),
                        child: Text(
                          policy.source.trim(),
                          style: GriotType.command(sheetContext),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'CURRENT RULINGS',
                        style: GriotType.sectionLabel(sheetContext),
                      ),
                      const SizedBox(height: 8),
                      for (final action in StoryAction.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 62,
                                child: Text(
                                  verdicts[action]!.allowed ? 'ALLOW' : 'DENY',
                                  style: GriotType.sectionLabel(sheetContext)
                                      .copyWith(
                                    color: verdicts[action]!.allowed
                                        ? scheme.inkBright
                                        : scheme.danger,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  action.symbol,
                                  style: GriotType.command(sheetContext),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TtyButton(
                label: 'CLOSE',
                accent: scheme.inkDim,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}
