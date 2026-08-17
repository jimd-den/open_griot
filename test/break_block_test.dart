import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/api_credentials/domain/entities/pipe_credentials.dart';
import 'package:open_griot/foundation/failure.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/story_forge/data/datasources/story_forge_local_data_source.dart';
import 'package:open_griot/story_forge/data/repositories/story_forge_repository_impl.dart';
import 'package:open_griot/story_forge/domain/entities/beat_stage.dart';
import 'package:open_griot/story_forge/domain/entities/chapter.dart';
import 'package:open_griot/story_forge/domain/entities/provocation.dart';
import 'package:open_griot/story_forge/domain/entities/story_beat.dart';
import 'package:open_griot/story_forge/domain/policy/story_action.dart';
import 'package:open_griot/story_forge/domain/repositories/interrogator_repository.dart';
import 'package:open_griot/story_forge/domain/repositories/story_forge_repository.dart';
import 'package:open_griot/story_forge/domain/usecases/break_block.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Returns whatever it is told to, so the use case's own judging can be
/// checked against replies a real model would only produce occasionally.
class _ScriptedInterrogator implements InterrogatorRepository {
  _ScriptedInterrogator(this._reply);

  final Result<List<Provocation>> _reply;

  InterrogationBrief? sawBrief;

  @override
  Future<Result<List<Provocation>>> interrogate(InterrogationBrief brief) async {
    sawBrief = brief;
    return _reply;
  }
}

Provocation _line(String beatId, StoryAction action, String text) =>
    Provocation(
      id: 'prv-${text.hashCode}',
      beatId: beatId,
      action: action,
      text: text,
      askedAt: DateTime(2026, 8, 16),
    );

void main() {
  late StoryForgeRepository forge;
  late StoryBeat beat;

  const usable = PipeCredentials(
    apiKey: 'sk-or-v1-test',
    modelId: 'google/gemini-2.0-flash-001',
  );

  const manuscript =
      'The green cursor blinked once, paused, and held. Maya did not move.';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    forge = StoryForgeRepositoryImpl(SharedPrefsStoryForgeDataSource(prefs));

    final chapter = ((await forge.createChapter(
      storyId: 'buf-1',
      title: 'awakening',
    )) as Ok<Chapter>)
        .value;

    beat = ((await forge.createBeat(
      chapterId: chapter.id,
      title: 'boot sequence',
      stage: BeatStage.inciting,
    )) as Ok<StoryBeat>)
        .value
        .copyWith(manuscript: manuscript);
  });

  BreakBlockInput inputFor({PipeCredentials credentials = usable}) =>
      BreakBlockInput(
        beat: beat,
        artifactNames: const ['RADAR_04.PNG'],
        credentials: credentials,
      );

  test('admits questions and keeps them', () async {
    final interrogator = _ScriptedInterrogator(
      Ok([
        _line(beat.id, StoryAction.askSensoryQuestion, 'What does the deck smell like?'),
        _line(beat.id, StoryAction.proposeStakesEscalation, 'What breaks if she waits?'),
      ]),
    );

    final outcome = await BreakBlock(interrogator, forge)(inputFor());
    final value = (outcome as Ok<BreakBlockOutcome>).value;

    expect(value.provocations, hasLength(2));
    expect(value.refusedCount, 0);
    expect(value.verdict.allowed, isTrue);

    // And they survive a reload — the panel is a log, not a flash of text.
    final reloaded =
        ((await forge.loadProvocations(beat.id)) as Ok<List<Provocation>>)
            .value;
    expect(reloaded, hasLength(2));
  });

  test('refuses prose and says how much it refused', () async {
    final interrogator = _ScriptedInterrogator(
      Ok([
        _line(beat.id, StoryAction.askSensoryQuestion, 'What is she listening for?'),
        _line(beat.id, StoryAction.generateProse, 'She reached out and typed a reply.'),
        _line(beat.id, StoryAction.generateProse, 'The hull groaned around her.'),
      ]),
    );

    final outcome = await BreakBlock(interrogator, forge)(inputFor());
    final value = (outcome as Ok<BreakBlockOutcome>).value;

    expect(value.provocations, hasLength(1));
    expect(value.refusedCount, 2);

    // The prose never reached storage at all.
    final stored =
        ((await forge.loadProvocations(beat.id)) as Ok<List<Provocation>>)
            .value;
    expect(stored.map((p) => p.action), everyElement(isNot(StoryAction.generateProse)));
  });

  test('a reply that is entirely prose is an error, not an empty panel',
      () async {
    final interrogator = _ScriptedInterrogator(
      Ok([
        _line(beat.id, StoryAction.generateProse, 'She reached out and typed a reply.'),
      ]),
    );

    final outcome = await BreakBlock(interrogator, forge)(inputFor());

    expect(outcome, isA<Err<BreakBlockOutcome>>());
    expect(
      (outcome as Err).failure.message,
      contains('no-ghostwrite policy refused all 1'),
    );
  });

  test('never calls the model without a key', () async {
    final interrogator = _ScriptedInterrogator(const Ok([]));

    final outcome = await BreakBlock(interrogator, forge)(
      inputFor(credentials: PipeCredentials.empty),
    );

    expect(outcome, isA<Err<BreakBlockOutcome>>());
    expect((outcome as Err).failure, isA<CredentialFailure>());
    expect(interrogator.sawBrief, isNull);
  });

  test('will not interrogate a passage that has not been written yet',
      () async {
    beat = beat.copyWith(manuscript: 'short');
    final interrogator = _ScriptedInterrogator(const Ok([]));

    final outcome = await BreakBlock(interrogator, forge)(inputFor());

    expect((outcome as Err).failure.message, contains('will not start it'));
    expect(interrogator.sawBrief, isNull);
  });

  test('the brief carries the beat, the stage and the shelf', () async {
    final interrogator = _ScriptedInterrogator(
      Ok([_line(beat.id, StoryAction.askSensoryQuestion, 'What is she listening for?')]),
    );

    await BreakBlock(interrogator, forge)(inputFor());

    final brief = interrogator.sawBrief!;
    expect(brief.beatTitle, 'boot sequence');
    expect(brief.stage, BeatStage.inciting);
    expect(brief.artifactNames, ['RADAR_04.PNG']);
    expect(brief.manuscript, manuscript);
  });
}
