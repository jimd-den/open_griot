import '../../../foundation/scheme/scheme_policy.dart';
import 'debate_action.dart';

/// The rule every debate turn passes through, in the language the user can
/// read and change.
class DebatePolicy {
  DebatePolicy({String? source}) : source = source ?? defaultSource;

  static const String defaultSource = '''
; --- prelude -------------------------------------------------------------
; GRIOT hands the policy an association list describing one segment of one
; turn:  ((role panelist) (action analyze))

(define (field key state)
  (cond ((null? state) '())
        ((eq? (car (car state)) key) (car (cdr (car state))))
        (else (field key (cdr state)))))

(define (role state) (field 'role state))
(define (action state) (field 'action state))

; --- the rule ------------------------------------------------------------

(define-policy (debate-turn state)
  (deny-action  'generate-narrative-prose)
  (deny-action  'continue-user-manuscript)
  (allow-action 'analyze)
  (allow-action 'cite-entities)
  (allow-action 'challenge-prior-turn)
  (allow-action 'ask-socratic-question))
''';

  final String source;

  PolicyRuling judge({required DebateAction action, String role = 'panelist'}) =>
      SchemePolicy(
        source: source,
        knownSymbols: {for (final a in DebateAction.values) a.symbol},
      ).rule(
        action: action.symbol,
        state: {'role': role, 'action': action.symbol},
      );

  /// Every action, judged. The rules sheet renders this rather than a
  /// hand-written summary, so what the screen claims and what the engine does
  /// cannot drift apart.
  List<PolicyRuling> auditAll({String role = 'panelist'}) => [
        for (final action in DebateAction.values)
          judge(action: action, role: role),
      ];
}
