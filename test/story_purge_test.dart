import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/story_forge/data/datasources/story_forge_local_data_source.dart';
import 'package:open_griot/story_forge/data/repositories/story_forge_disposal_listener.dart';
import 'package:open_griot/story_forge/data/repositories/story_forge_repository_impl.dart';
import 'package:open_griot/story_forge/domain/entities/beat_stage.dart';
import 'package:open_griot/story_forge/domain/entities/chapter.dart';
import 'package:open_griot/story_forge/domain/entities/provocation.dart';
import 'package:open_griot/story_forge/domain/entities/story_beat.dart';
import 'package:open_griot/story_forge/domain/entities/visual_artifact.dart';
import 'package:open_griot/story_forge/domain/policy/story_action.dart';
import 'package:open_griot/story_forge/domain/repositories/story_forge_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A deleted buffer should leave nothing behind in the story forge.
void main() {
  late StoryForgeRepository forge;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    forge = StoryForgeRepositoryImpl(SharedPrefsStoryForgeDataSource(prefs));
  });

  /// Builds a whole story — chapter, beat, artifact, provocation — and returns
  /// the beat, which is the handle everything else is reachable through.
  Future<StoryBeat> buildStory(String storyId) async {
    final chapter =
        ((await forge.createChapter(storyId: storyId, title: 'ch')) as Ok<Chapter>)
            .value;
    final beat = ((await forge.createBeat(
      chapterId: chapter.id,
      title: 'beat',
      stage: BeatStage.rising,
    )) as Ok<StoryBeat>)
        .value;

    await forge.pinArtifact(
      beatId: beat.id,
      filename: 'REF.PNG',
      path: 'file:///tmp/ref.png',
    );
    await forge.recordProvocations(
      beatId: beat.id,
      provocations: [
        Provocation(
          id: 'prv-1-$storyId',
          beatId: beat.id,
          action: StoryAction.askSensoryQuestion,
          text: 'What does it sound like?',
          askedAt: DateTime(2026, 8, 16),
        ),
      ],
    );
    return beat;
  }

  test('purging a story clears its chapters, beats, artifacts and log',
      () async {
    final doomed = await buildStory('buf-doomed');
    final kept = await buildStory('buf-kept');

    await StoryForgeDisposalListener(forge).onBuffersDeleted(['buf-doomed']);

    expect(
      ((await forge.loadChapters('buf-doomed')) as Ok<List<Chapter>>).value,
      isEmpty,
    );
    expect(
      ((await forge.loadBeats(doomed.chapterId)) as Ok<List<StoryBeat>>).value,
      isEmpty,
    );
    expect(
      ((await forge.loadArtifacts(doomed.id)) as Ok<List<VisualArtifact>>)
          .value,
      isEmpty,
    );
    expect(
      ((await forge.loadProvocations(doomed.id)) as Ok<List<Provocation>>)
          .value,
      isEmpty,
    );

    // The neighbouring story is untouched.
    expect(
      ((await forge.loadChapters('buf-kept')) as Ok<List<Chapter>>).value,
      hasLength(1),
    );
    expect(
      ((await forge.loadArtifacts(kept.id)) as Ok<List<VisualArtifact>>).value,
      hasLength(1),
    );
    expect(
      ((await forge.loadProvocations(kept.id)) as Ok<List<Provocation>>).value,
      hasLength(1),
    );
  });

  test('purging a buffer that never had a story is harmless', () async {
    await buildStory('buf-kept');

    final result = await forge.purgeStories(['buf-never-a-story']);

    expect(result, isA<Ok<void>>());
    expect(
      ((await forge.loadChapters('buf-kept')) as Ok<List<Chapter>>).value,
      hasLength(1),
    );
  });

  test('chapters and beats are numbered per story, from what is there',
      () async {
    await forge.createChapter(storyId: 'buf-1', title: 'one');
    await forge.createChapter(storyId: 'buf-1', title: 'two');
    await forge.createChapter(storyId: 'buf-2', title: 'other');

    final mine = ((await forge.loadChapters('buf-1')) as Ok<List<Chapter>>).value;
    expect(mine.map((c) => c.ordinal), [1, 2]);
    expect(mine.map((c) => c.tabLabel), ['CH.01', 'CH.02']);

    final other =
        ((await forge.loadChapters('buf-2')) as Ok<List<Chapter>>).value;
    expect(other.single.ordinal, 1);
  });
}
