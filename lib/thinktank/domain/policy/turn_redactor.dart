import 'package:equatable/equatable.dart';

import 'debate_action.dart';
import 'debate_policy.dart';
import 'prose_sieve.dart';

/// One labelled piece of a turn, as the agent sent it.
class TurnSegment extends Equatable {
  const TurnSegment({required this.action, required this.text});

  final DebateAction action;
  final String text;

  @override
  List<Object?> get props => [action, text];
}

/// A turn's text after the policy has run over it.
class RedactedTurn extends Equatable {
  const RedactedTurn({required this.content, required this.redactionCount});

  /// Safe to render. Denied spans have already been replaced.
  final String content;

  final int redactionCount;

  bool get isEmpty => content.trim().isEmpty;

  @override
  List<Object?> get props => [content, redactionCount];
}

/// Applies the debate policy to a turn, segment by segment.
///
/// The SRD is specific about the shape of the failure: a violation is
/// **redacted in place and visible**, never silently rewritten and never
/// quietly dropped. A turn that was half analysis and half ghostwriting keeps
/// the analysis and shows a marker where the prose was — the user learns both
/// what the panel found and that the guardrail fired.
abstract final class TurnRedactor {
  static const String marker = '[REDACTED: prose generation denied]';

  static RedactedTurn apply(
    List<TurnSegment> segments, {
    required DebatePolicy policy,
    String manuscript = '',
    String role = 'panelist',
  }) {
    final rendered = <String>[];
    var redactions = 0;
    var lastWasRedaction = false;

    for (final segment in segments) {
      if (segment.text.trim().isEmpty) continue;

      final effective = ProseSieve.reclassify(
        segment.action,
        segment.text,
        manuscript: manuscript,
      );

      if (policy.judge(action: effective, role: role).allowed) {
        rendered.add(segment.text.trim());
        lastWasRedaction = false;
        continue;
      }

      redactions++;
      // Consecutive denials collapse into a single marker. Three markers in a
      // row would say nothing that one does not, and would bury the analysis
      // that survived.
      if (!lastWasRedaction) rendered.add(marker);
      lastWasRedaction = true;
    }

    return RedactedTurn(
      content: rendered.join('\n\n'),
      redactionCount: redactions,
    );
  }
}
