import 'dart:math';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/beat_stage.dart';
import '../../domain/entities/chapter.dart';
import '../../domain/entities/provocation.dart';
import '../../domain/entities/story_beat.dart';
import '../../domain/entities/visual_artifact.dart';
import '../../domain/repositories/story_forge_repository.dart';
import '../datasources/story_forge_local_data_source.dart';
import '../models/story_forge_models.dart';

class StoryForgeRepositoryImpl implements StoryForgeRepository {
  StoryForgeRepositoryImpl(this._local);

  final StoryForgeLocalDataSource _local;
  final Random _random = Random();

  String _newId(String prefix) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return '$prefix-$stamp-$salt';
  }

  Future<Result<T>> _guard<T>(
    Future<T> Function() work, {
    required String whenFailed,
  }) async {
    try {
      return Ok(await work());
    } catch (error) {
      return Err(StorageFailure('$whenFailed ($error)'));
    }
  }

  @override
  Future<Result<List<Chapter>>> loadChapters(String storyId) => _guard(
        () async {
          final rows = await _local.readChapters();
          final mine = rows.where((c) => c.storyId == storyId).toList()
            ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
          return List<Chapter>.unmodifiable(mine.map((c) => c.toEntity()));
        },
        whenFailed: 'Could not read the chapter list.',
      );

  @override
  Future<Result<Chapter>> createChapter({
    required String storyId,
    required String title,
  }) =>
      _guard(
        () async {
          final rows = await _local.readChapters();
          // Ordinals are per story, and are assigned from what is already
          // there rather than stored as a counter — one less thing that can
          // disagree with the rows themselves.
          final ordinal =
              rows.where((c) => c.storyId == storyId).length + 1;
          final created = ChapterModel(
            id: _newId('chp'),
            storyId: storyId,
            ordinal: ordinal,
            title: title,
          );
          await _local.writeChapters([...rows, created]);
          return created.toEntity();
        },
        whenFailed: 'Could not create the chapter.',
      );

  @override
  Future<Result<List<StoryBeat>>> loadBeats(String chapterId) => _guard(
        () async {
          final rows = await _local.readBeats();
          final mine = rows.where((b) => b.chapterId == chapterId).toList()
            ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
          return List<StoryBeat>.unmodifiable(mine.map((b) => b.toEntity()));
        },
        whenFailed: 'Could not read this chapter.',
      );

  @override
  Future<Result<StoryBeat>> createBeat({
    required String chapterId,
    required String title,
    required BeatStage stage,
  }) =>
      _guard(
        () async {
          final rows = await _local.readBeats();
          final ordinal = rows.where((b) => b.chapterId == chapterId).length + 1;
          final created = StoryBeatModel(
            id: _newId('bea'),
            chapterId: chapterId,
            ordinal: ordinal,
            title: title,
            stage: stage.name,
            manuscript: '',
            updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
          );
          await _local.writeBeats([...rows, created]);
          return created.toEntity();
        },
        whenFailed: 'Could not create the beat.',
      );

  @override
  Future<Result<StoryBeat>> saveManuscript({
    required String beatId,
    required String manuscript,
  }) =>
      _guard(
        () async {
          final rows = await _local.readBeats();
          if (!rows.any((b) => b.id == beatId)) {
            throw StateError('beat $beatId is no longer on disk');
          }
          late StoryBeatModel saved;
          final updated = rows.map((beat) {
            if (beat.id != beatId) return beat;
            saved = beat.copyWith(
              manuscript: manuscript,
              updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
            );
            return saved;
          }).toList(growable: false);
          await _local.writeBeats(updated);
          return saved.toEntity();
        },
        whenFailed: 'Could not save the manuscript.',
      );

  @override
  Future<Result<List<VisualArtifact>>> loadArtifacts(String beatId) => _guard(
        () async {
          final rows = await _local.readArtifacts();
          final mine = rows.where((a) => a.beatId == beatId).toList()
            ..sort((a, b) => a.pinnedAtMillis.compareTo(b.pinnedAtMillis));
          return List<VisualArtifact>.unmodifiable(
            mine.map((a) => a.toEntity()),
          );
        },
        whenFailed: 'Could not read the artifact shelf.',
      );

  @override
  Future<Result<VisualArtifact>> pinArtifact({
    required String beatId,
    required String filename,
    required String path,
  }) =>
      _guard(
        () async {
          final rows = await _local.readArtifacts();
          final created = VisualArtifactModel(
            id: _newId('art'),
            beatId: beatId,
            filename: filename,
            path: path,
            pinnedAtMillis: DateTime.now().millisecondsSinceEpoch,
          );
          await _local.writeArtifacts([...rows, created]);
          return created.toEntity();
        },
        whenFailed: 'Could not pin that reference.',
      );

  @override
  Future<Result<List<Provocation>>> loadProvocations(String beatId) => _guard(
        () async => _provocationsFor(beatId, await _local.readProvocations()),
        whenFailed: 'Could not read the interrogation log.',
      );

  @override
  Future<Result<List<Provocation>>> recordProvocations({
    required String beatId,
    required List<Provocation> provocations,
  }) =>
      _guard(
        () async {
          final rows = await _local.readProvocations();
          final added = [
            ...rows,
            ...provocations.map(ProvocationModel.fromEntity),
          ];
          await _local.writeProvocations(added);
          return _provocationsFor(beatId, added);
        },
        whenFailed: 'Could not save the provocations.',
      );

  @override
  Future<Result<void>> purgeStories(List<String> storyIds) => _guard(
        () async {
          if (storyIds.isEmpty) return;
          final doomedStories = storyIds.toSet();

          final chapters = await _local.readChapters();
          final doomedChapters = {
            for (final chapter in chapters)
              if (doomedStories.contains(chapter.storyId)) chapter.id,
          };
          if (doomedChapters.isEmpty) return;

          final beats = await _local.readBeats();
          final doomedBeats = {
            for (final beat in beats)
              if (doomedChapters.contains(beat.chapterId)) beat.id,
          };

          final artifacts = await _local.readArtifacts();
          final provocations = await _local.readProvocations();

          await _local.writeChapters(
            chapters
                .where((c) => !doomedStories.contains(c.storyId))
                .toList(growable: false),
          );
          await _local.writeBeats(
            beats
                .where((b) => !doomedChapters.contains(b.chapterId))
                .toList(growable: false),
          );
          await _local.writeArtifacts(
            artifacts
                .where((a) => !doomedBeats.contains(a.beatId))
                .toList(growable: false),
          );
          await _local.writeProvocations(
            provocations
                .where((p) => !doomedBeats.contains(p.beatId))
                .toList(growable: false),
          );
        },
        whenFailed: 'Could not clear the deleted stories.',
      );

  /// Newest first — the panel shows the round that just arrived at the top,
  /// with the beat's earlier questions still readable underneath it.
  List<Provocation> _provocationsFor(
    String beatId,
    List<ProvocationModel> rows,
  ) {
    final mine = rows
        .where((p) => p.beatId == beatId)
        .map((p) => p.toEntity())
        .whereType<Provocation>()
        .toList()
      ..sort((a, b) => b.askedAt.compareTo(a.askedAt));
    return List<Provocation>.unmodifiable(mine);
  }
}
