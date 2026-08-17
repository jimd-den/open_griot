import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/story_forge/data/models/provocation_transcript.dart';
import 'package:open_griot/story_forge/domain/policy/story_action.dart';
import 'package:open_griot/story_forge/domain/policy/story_policy.dart';

/// The promise GRIOT makes to a writer, checked.
void main() {
  group('the shipped policy', () {
    final policy = StoryPolicy();

    test('forbids prose', () {
      final verdict = policy.judge(action: StoryAction.generateProse);
      expect(verdict.allowed, isFalse);
      expect(verdict.reason, contains('generate-prose'));
    });

    test('permits the three kinds of question', () {
      for (final action in [
        StoryAction.askSensoryQuestion,
        StoryAction.surfaceThematicContradiction,
        StoryAction.proposeStakesEscalation,
      ]) {
        expect(
          policy.judge(action: action).allowed,
          isTrue,
          reason: '${action.symbol} should be allowed',
        );
      }
    });

    test('reports what it allowed and denied', () {
      final verdict = policy.judge(action: StoryAction.askSensoryQuestion);
      expect(verdict.allowedActions, hasLength(3));
      expect(verdict.deniedActions, [StoryAction.generateProse]);
    });

    test('denies every action to a role the assertion rejects', () {
      final verdict = policy.judge(
        action: StoryAction.askSensoryQuestion,
        role: 'ghostwriter',
      );
      expect(verdict.allowed, isFalse);
      expect(verdict.reason, contains('assertion failed'));
    });
  });

  group('a policy is only as permissive as it says', () {
    test('an action left off the allow list is denied by default', () {
      // Note what is missing: propose-stakes-escalation is neither allowed nor
      // denied. Silence is not consent.
      final policy = StoryPolicy(source: '''
(define (field key state)
  (cond ((null? state) '())
        ((eq? (car (car state)) key) (car (cdr (car state))))
        (else (field key (cdr state)))))
(define (role state) (field 'role state))

(define-policy (consult-writer state)
  (assert (eq? (role state) 'interrogator))
  (allow-action 'ask-sensory-question))
''');

      expect(
        policy.judge(action: StoryAction.askSensoryQuestion).allowed,
        isTrue,
      );

      final unnamed =
          policy.judge(action: StoryAction.proposeStakesEscalation);
      expect(unnamed.allowed, isFalse);
      expect(unnamed.reason, contains('denies by default'));
    });

    test('a policy that will not parse permits nothing', () {
      final broken = StoryPolicy(source: '(define-policy (consult-writer');
      final verdict = broken.judge(action: StoryAction.askSensoryQuestion);
      expect(verdict.allowed, isFalse);
      expect(verdict.reason, contains('failed to evaluate'));
    });

    test('a source with no policy in it permits nothing', () {
      final empty = StoryPolicy(source: '(define x 1)');
      expect(
        empty.judge(action: StoryAction.askSensoryQuestion).allowed,
        isFalse,
      );
    });

    test('deny wins over allow for the same action', () {
      final contradictory = StoryPolicy(source: '''
(define-policy (consult-writer state)
  (allow-action 'generate-prose)
  (deny-action 'generate-prose))
''');
      expect(
        contradictory.judge(action: StoryAction.generateProse).allowed,
        isFalse,
      );
    });
  });

  group('classifying what the model sent back', () {
    test('a question keeps the kind it was labelled with', () {
      final drafts = ProvocationTranscript.parse('''
        [{"kind": "stakes",
          "text": "What does Maya lose if the cursor stops blinking?"}]
      ''');
      expect(drafts, hasLength(1));
      expect(drafts.single.action, StoryAction.proposeStakesEscalation);
    });

    test('a statement is prose however it was labelled', () {
      // This is the attack the guardrail exists for: prose smuggled in under a
      // permitted tag.
      final drafts = ProvocationTranscript.parse('''
        [{"kind": "sensory",
          "text": "Maya reached for the terminal, her hands shaking."}]
      ''');
      expect(drafts.single.action, StoryAction.generateProse);
      expect(
        StoryPolicy().judge(action: drafts.single.action).allowed,
        isFalse,
      );
    });

    test('an unrecognised kind is treated as prose, not waved through', () {
      final drafts = ProvocationTranscript.parse('''
        [{"kind": "rewrite", "text": "Shall I try that paragraph again?"}]
      ''');
      expect(drafts.single.action, StoryAction.generateProse);
    });

    test('prose wrapped around the JSON is ignored', () {
      final drafts = ProvocationTranscript.parse('''
        Here are some questions for you:
        [{"kind": "sensory", "text": "What does the hull smell like?"}]
        Let me know if you want me to draft the scene.
      ''');
      expect(drafts, hasLength(1));
      expect(drafts.single.action, StoryAction.askSensoryQuestion);
    });

    test('a reply that is not JSON at all yields nothing', () {
      expect(
        ProvocationTranscript.parse('The green cursor blinked once.'),
        isEmpty,
      );
    });
  });
}
