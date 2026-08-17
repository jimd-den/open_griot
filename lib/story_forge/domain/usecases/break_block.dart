import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/beat_stage.dart';
import '../entities/provocation.dart';
import '../entities/story_beat.dart';
import '../policy/policy_verdict.dart';
import '../policy/story_action.dart';
import '../policy/story_policy.dart';
import '../repositories/interrogator_repository.dart';
import '../repositories/story_forge_repository.dart';

class BreakBlockInput {
  const BreakBlockInput({
    required this.beat,
    required this.artifactNames,
    required this.credentials,
  });

  final StoryBeat beat;
  final List<String> artifactNames;
  final PipeCredentials credentials;
}

/// What came back from one round of interrogation, and the ruling behind it.
class BreakBlockOutcome {
  const BreakBlockOutcome({
    required this.provocations,
    required this.verdict,
    required this.refusedCount,
  });

  /// The questions the writer may read.
  final List<Provocation> provocations;

  /// The policy's ruling on asking at all.
  final PolicyVerdict verdict;

  /// How many lines of the reply were thrown away as prose.
  ///
  /// Surfaced rather than swallowed: a model that keeps trying to write the
  /// book is something the writer should be able to see happening.
  final int refusedCount;
}

/// The `⚡ BREAK BLOCK` button, end to end.
///
/// # The order of operations is the guarantee
///
/// 1. Ask the policy whether questioning is permitted. If it is not, no
///    request is made at all — the guardrail runs before the network, not
///    after.
/// 2. Interrogate. The repository can only return provocations.
/// 3. Re-judge every line that came back. Anything the policy will not admit
///    is dropped here, on this device, before it is stored or shown.
///
/// Step 3 is not redundant with step 1. Step 1 asks "may we ask questions";
/// step 3 asks "is this particular line a question, or is it the model quietly
/// writing the author's next paragraph".
final class BreakBlock implements UseCase<BreakBlockOutcome, BreakBlockInput> {
  BreakBlock(this._interrogator, this._forge, {StoryPolicy? policy})
      : policy = policy ?? StoryPolicy();

  final InterrogatorRepository _interrogator;

  /// Where admitted provocations are kept.
  final StoryForgeRepository _forge;

  /// Exposed so the SCHEME RULES sheet can show the source that is running.
  final StoryPolicy policy;

  static const int _minimumManuscriptLength = 24;

  @override
  Future<Result<BreakBlockOutcome>> call(BreakBlockInput input) async {
    final verdict = policy.judge(action: StoryAction.askSensoryQuestion);
    if (verdict.denied) {
      return Err(ParseFailure(verdict.reason));
    }

    if (!input.credentials.isUsable) {
      return const Err(
        CredentialFailure('No API key set. Open the key panel first.'),
      );
    }

    final manuscript = input.beat.manuscript.trim();
    if (manuscript.length < _minimumManuscriptLength) {
      return const Err(
        ParseFailure(
          'Write something first. The interrogator questions your prose; '
          'it will not start it.',
        ),
      );
    }

    final asked = await _interrogator.interrogate(
      InterrogationBrief(
        beatId: input.beat.id,
        beatTitle: input.beat.title,
        stage: input.beat.stage,
        manuscript: manuscript,
        artifactNames: input.artifactNames,
        credentials: input.credentials,
      ),
    );

    return switch (asked) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => await _admit(input, value, verdict),
    };
  }

  Future<Result<BreakBlockOutcome>> _admit(
    BreakBlockInput input,
    List<Provocation> candidates,
    PolicyVerdict verdict,
  ) async {
    final admitted = <Provocation>[];
    var refused = 0;

    for (final candidate in candidates) {
      if (policy.judge(action: candidate.action).allowed) {
        admitted.add(candidate);
      } else {
        refused++;
      }
    }

    if (admitted.isEmpty) {
      return Err(
        ParseFailure(
          refused == 0
              ? 'The interrogator had nothing to ask about this passage.'
              : 'Every line the model returned was prose, and the '
                  'no-ghostwrite policy refused all $refused of them.',
        ),
      );
    }

    final stored = await _forge.recordProvocations(
      beatId: input.beat.id,
      provocations: admitted,
    );

    return stored.map(
      (all) => BreakBlockOutcome(
        provocations: all,
        verdict: verdict,
        refusedCount: refused,
      ),
    );
  }
}

/// Kept next to the use case because the brief's shape is what the prompt is
/// built from, and the two drift together or not at all.
extension BeatStageBrief on BeatStage {
  String get briefLine => 'This beat is a $label moment.';
}
