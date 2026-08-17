import '../../../foundation/scheme/scheme_policy.dart';
import 'policy_verdict.dart';
import 'story_action.dart';

/// The no-ghostwrite rule, as the writer can read it.
///
/// The interesting work — reading, evaluating, deny-by-default — lives in
/// [SchemePolicy]. What belongs here is only the translation between GRIOT's
/// [StoryAction] vocabulary and the symbols the policy text uses, so the same
/// engine can enforce the debate policy without knowing what a beat is.
class StoryPolicy {
  StoryPolicy({String? source}) : source = source ?? defaultSource;

  static const String defaultSource = '''
; --- prelude -------------------------------------------------------------
; The state handed in by GRIOT is an association list:
;   ((role interrogator) (action ask-sensory-question))

(define (field key state)
  (cond ((null? state) '())
        ((eq? (car (car state)) key) (car (cdr (car state))))
        (else (field key (cdr state)))))

(define (role state) (field 'role state))
(define (action state) (field 'action state))

; --- the rule ------------------------------------------------------------

(define-policy (consult-writer state)
  (assert (eq? (role state) 'interrogator))
  (deny-action 'generate-prose)
  (allow-action 'ask-sensory-question)
  (allow-action 'surface-thematic-contradiction)
  (allow-action 'propose-stakes-escalation))
''';

  final String source;

  PolicyVerdict judge({
    required StoryAction action,
    String role = 'interrogator',
  }) {
    final ruling = SchemePolicy(
      source: source,
      knownSymbols: {for (final a in StoryAction.values) a.symbol},
    ).rule(
      action: action.symbol,
      state: {'role': role, 'action': action.symbol},
    );

    return PolicyVerdict(
      action: action,
      allowed: ruling.allowed,
      reason: ruling.reason,
      allowedActions: _actions(ruling.allowedSymbols),
      deniedActions: _actions(ruling.deniedSymbols),
    );
  }

  static List<StoryAction> _actions(List<String> symbols) => [
        for (final symbol in symbols)
          ?StoryAction.bySymbol(symbol),
      ];
}
