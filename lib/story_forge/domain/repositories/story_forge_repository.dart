import '../../../foundation/result.dart';
import '../entities/beat_stage.dart';
import '../entities/chapter.dart';
import '../entities/provocation.dart';
import '../entities/story_beat.dart';
import '../entities/visual_artifact.dart';

/// Everything the story forge keeps between sessions.
///
/// Deliberately one repository rather than four. Chapters, beats, artifacts
/// and provocations are only ever read together — opening a story loads all of
/// them — and splitting them would mean four datasources racing to write the
/// same storage on every keystroke.
abstract interface class StoryForgeRepository {
  Future<Result<List<Chapter>>> loadChapters(String storyId);

  Future<Result<Chapter>> createChapter({
    required String storyId,
    required String title,
  });

  Future<Result<List<StoryBeat>>> loadBeats(String chapterId);

  Future<Result<StoryBeat>> createBeat({
    required String chapterId,
    required String title,
    required BeatStage stage,
  });

  Future<Result<StoryBeat>> saveManuscript({
    required String beatId,
    required String manuscript,
  });

  Future<Result<List<VisualArtifact>>> loadArtifacts(String beatId);

  Future<Result<VisualArtifact>> pinArtifact({
    required String beatId,
    required String filename,
    required String path,
  });

  Future<Result<List<Provocation>>> loadProvocations(String beatId);

  /// Appends a fresh round of provocations to a beat's history.
  Future<Result<List<Provocation>>> recordProvocations({
    required String beatId,
    required List<Provocation> provocations,
  });

  /// Removes every chapter, beat, artifact and provocation belonging to the
  /// given stories.
  ///
  /// Called when the buffers those stories grew out of are deleted. A story
  /// whose buffer is gone has no way back into the app, so keeping its rows
  /// would only mean storage that grows and never shrinks.
  Future<Result<void>> purgeStories(List<String> storyIds);
}
