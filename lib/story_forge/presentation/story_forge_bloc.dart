import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api_credentials/domain/usecases/read_credentials.dart';
import '../../foundation/failure.dart';
import '../../foundation/result.dart';
import '../../foundation/use_case.dart';
import '../domain/entities/beat_stage.dart';
import '../domain/entities/chapter.dart';
import '../domain/entities/provocation.dart';
import '../domain/entities/story_beat.dart';
import '../domain/entities/visual_artifact.dart';
import '../domain/policy/policy_verdict.dart';
import '../domain/usecases/break_block.dart';
import '../domain/usecases/create_beat.dart';
import '../domain/usecases/create_chapter.dart';
import '../domain/usecases/list_artifacts.dart';
import '../domain/usecases/list_beats.dart';
import '../domain/usecases/list_chapters.dart';
import '../domain/usecases/list_provocations.dart';
import '../domain/usecases/pin_artifact.dart';
import '../domain/usecases/save_manuscript.dart';

sealed class StoryForgeEvent extends Equatable {
  const StoryForgeEvent();

  @override
  List<Object?> get props => const [];
}

final class StoryForgeOpened extends StoryForgeEvent {
  const StoryForgeOpened();
}

final class ChapterSelected extends StoryForgeEvent {
  const ChapterSelected(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

final class ChapterCreated extends StoryForgeEvent {
  const ChapterCreated(this.title);

  final String title;

  @override
  List<Object?> get props => [title];
}

final class BeatSelected extends StoryForgeEvent {
  const BeatSelected(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

final class BeatCreated extends StoryForgeEvent {
  const BeatCreated({required this.title, required this.stage});

  final String title;
  final BeatStage stage;

  @override
  List<Object?> get props => [title, stage];
}

/// The writer typed. Held, not yet written to disk.
final class ManuscriptEdited extends StoryForgeEvent {
  const ManuscriptEdited(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// Commit whatever is in the draft.
final class ManuscriptSaved extends StoryForgeEvent {
  const ManuscriptSaved();
}

final class ArtifactPinRequested extends StoryForgeEvent {
  const ArtifactPinRequested();
}

final class BlockBreakRequested extends StoryForgeEvent {
  const BlockBreakRequested();
}

enum StoryForgeStatus { initial, loading, ready, interrogating, failure }

class StoryForgeState extends Equatable {
  const StoryForgeState({
    this.status = StoryForgeStatus.initial,
    this.chapters = const [],
    this.chapterIndex = 0,
    this.beats = const [],
    this.beatIndex = 0,
    this.artifacts = const [],
    this.provocations = const [],
    this.draft = '',
    this.verdict,
    this.refusedCount = 0,
    this.failure,
  });

  final StoryForgeStatus status;

  final List<Chapter> chapters;
  final int chapterIndex;

  final List<StoryBeat> beats;
  final int beatIndex;

  final List<VisualArtifact> artifacts;
  final List<Provocation> provocations;

  /// What is in the editor right now, saved or not.
  final String draft;

  /// The policy's last ruling, shown beside the provocations.
  final PolicyVerdict? verdict;

  /// How many lines the policy threw out on the last run.
  final int refusedCount;

  final Failure? failure;

  Chapter? get chapter =>
      chapterIndex < chapters.length ? chapters[chapterIndex] : null;

  StoryBeat? get beat => beatIndex < beats.length ? beats[beatIndex] : null;

  bool get isBusy =>
      status == StoryForgeStatus.loading ||
      status == StoryForgeStatus.interrogating;

  /// `CH: 03` for the status bar.
  String get chapterBadge =>
      chapter == null ? 'CH: --' : 'CH: ${chapter!.ordinal.toString().padLeft(2, '0')}';

  StoryForgeState copyWith({
    StoryForgeStatus? status,
    List<Chapter>? chapters,
    int? chapterIndex,
    List<StoryBeat>? beats,
    int? beatIndex,
    List<VisualArtifact>? artifacts,
    List<Provocation>? provocations,
    String? draft,
    PolicyVerdict? verdict,
    int? refusedCount,
    Failure? failure,
  }) =>
      StoryForgeState(
        status: status ?? this.status,
        chapters: chapters ?? this.chapters,
        chapterIndex: chapterIndex ?? this.chapterIndex,
        beats: beats ?? this.beats,
        beatIndex: beatIndex ?? this.beatIndex,
        artifacts: artifacts ?? this.artifacts,
        provocations: provocations ?? this.provocations,
        draft: draft ?? this.draft,
        verdict: verdict ?? this.verdict,
        refusedCount: refusedCount ?? this.refusedCount,
        failure: failure,
      );

  @override
  List<Object?> get props => [
        status,
        chapters,
        chapterIndex,
        beats,
        beatIndex,
        artifacts,
        provocations,
        draft,
        verdict,
        refusedCount,
        failure,
      ];
}

/// Drives the story forge screen.
///
/// # Why the draft is held in state and saved on demand
///
/// Writing to storage on every keystroke would be the simplest thing to write
/// and the worst thing to use: a re-encode of the whole beat list per
/// character. The draft lives in state while the writer types, and is
/// committed at the three moments where losing it would matter — leaving the
/// beat, asking the interrogator, and closing the screen.
class StoryForgeBloc extends Bloc<StoryForgeEvent, StoryForgeState> {
  StoryForgeBloc({
    required this.storyId,
    required this.listChapters,
    required this.createChapter,
    required this.listBeats,
    required this.createBeat,
    required this.saveManuscript,
    required this.listArtifacts,
    required this.pinArtifact,
    required this.listProvocations,
    required this.breakBlock,
    required this.readCredentials,
  }) : super(const StoryForgeState()) {
    on<StoryForgeOpened>(_onOpened);
    on<ChapterSelected>(_onChapterSelected);
    on<ChapterCreated>(_onChapterCreated);
    on<BeatSelected>(_onBeatSelected);
    on<BeatCreated>(_onBeatCreated);
    on<ManuscriptEdited>(_onManuscriptEdited);
    on<ManuscriptSaved>(_onManuscriptSaved);
    on<ArtifactPinRequested>(_onArtifactPinRequested);
    on<BlockBreakRequested>(_onBlockBreakRequested);
  }

  /// The buffer this story grew out of.
  final String storyId;

  final ListChapters listChapters;
  final CreateChapter createChapter;
  final ListBeats listBeats;
  final CreateBeat createBeat;
  final SaveManuscript saveManuscript;
  final ListArtifacts listArtifacts;
  final PinArtifact pinArtifact;
  final ListProvocations listProvocations;
  final BreakBlock breakBlock;
  final ReadCredentials readCredentials;

  Future<void> _onOpened(
    StoryForgeOpened event,
    Emitter<StoryForgeState> emit,
  ) async {
    emit(state.copyWith(status: StoryForgeStatus.loading));

    final chapters = await listChapters(storyId);
    if (chapters case Err(:final failure)) {
      return emit(_fail(failure));
    }

    final list = (chapters as Ok<List<Chapter>>).value;
    emit(state.copyWith(chapters: list, chapterIndex: 0));

    if (list.isEmpty) {
      return emit(state.copyWith(
        status: StoryForgeStatus.ready,
        beats: const [],
        artifacts: const [],
        provocations: const [],
        draft: '',
      ));
    }

    await _loadChapter(list.first.id, emit);
  }

  Future<void> _onChapterSelected(
    ChapterSelected event,
    Emitter<StoryForgeState> emit,
  ) async {
    if (event.index < 0 || event.index >= state.chapters.length) return;
    if (event.index == state.chapterIndex) return;

    await _commitDraft(emit);
    emit(state.copyWith(
      chapterIndex: event.index,
      status: StoryForgeStatus.loading,
    ));
    await _loadChapter(state.chapters[event.index].id, emit);
  }

  Future<void> _onChapterCreated(
    ChapterCreated event,
    Emitter<StoryForgeState> emit,
  ) async {
    final result = await createChapter(
      CreateChapterInput(storyId: storyId, title: event.title),
    );
    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok():
        add(const StoryForgeOpened());
    }
  }

  Future<void> _onBeatSelected(
    BeatSelected event,
    Emitter<StoryForgeState> emit,
  ) async {
    if (event.index < 0 || event.index >= state.beats.length) return;
    if (event.index == state.beatIndex) return;

    await _commitDraft(emit);
    emit(state.copyWith(beatIndex: event.index));
    await _loadBeat(state.beats[event.index], emit);
  }

  Future<void> _onBeatCreated(
    BeatCreated event,
    Emitter<StoryForgeState> emit,
  ) async {
    final chapter = state.chapter;
    if (chapter == null) {
      return emit(
        _fail(const StorageFailure('Make a chapter before making a beat.')),
      );
    }

    await _commitDraft(emit);

    final result = await createBeat(
      CreateBeatInput(
        chapterId: chapter.id,
        title: event.title,
        stage: event.stage,
      ),
    );

    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok():
        // Land on the beat that was just made — the writer asked for it in
        // order to start writing in it.
        final beats = await listBeats(chapter.id);
        if (beats case Err(:final failure)) return emit(_fail(failure));
        final list = (beats as Ok<List<StoryBeat>>).value;
        emit(state.copyWith(beats: list, beatIndex: list.length - 1));
        if (list.isNotEmpty) await _loadBeat(list.last, emit);
    }
  }

  void _onManuscriptEdited(
    ManuscriptEdited event,
    Emitter<StoryForgeState> emit,
  ) {
    emit(state.copyWith(draft: event.text));
  }

  Future<void> _onManuscriptSaved(
    ManuscriptSaved event,
    Emitter<StoryForgeState> emit,
  ) async {
    final saved = await _commitDraft(emit);
    if (saved case Err(:final failure)) emit(_fail(failure));
  }

  Future<void> _onArtifactPinRequested(
    ArtifactPinRequested event,
    Emitter<StoryForgeState> emit,
  ) async {
    final beat = state.beat;
    if (beat == null) {
      return emit(
        _fail(const StorageFailure('Pick a beat before pinning a reference.')),
      );
    }

    final result = await pinArtifact(beat.id);
    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok(value: null):
        // Picker dismissed. Nothing happened, so nothing is reported.
        break;
      case Ok():
        final artifacts = await listArtifacts(beat.id);
        if (artifacts case Ok(:final value)) {
          emit(state.copyWith(artifacts: value));
        }
    }
  }

  Future<void> _onBlockBreakRequested(
    BlockBreakRequested event,
    Emitter<StoryForgeState> emit,
  ) async {
    final beat = state.beat;
    if (beat == null) {
      return emit(
        _fail(const StorageFailure('Pick a beat before breaking block.')),
      );
    }

    // The interrogator must see what is actually on screen, not the last
    // thing that reached storage.
    await _commitDraft(emit);

    emit(state.copyWith(status: StoryForgeStatus.interrogating));

    final credentials = await readCredentials(const NoInput());
    if (credentials case Err(:final failure)) return emit(_fail(failure));

    final outcome = await breakBlock(
      BreakBlockInput(
        beat: beat.copyWith(manuscript: state.draft),
        artifactNames: [for (final a in state.artifacts) a.filename],
        credentials: (credentials as Ok).value,
      ),
    );

    switch (outcome) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok(:final value):
        emit(
          state.copyWith(
            status: StoryForgeStatus.ready,
            provocations: value.provocations,
            verdict: value.verdict,
            refusedCount: value.refusedCount,
          ),
        );
    }
  }

  // --- Shared loading -------------------------------------------------------

  Future<void> _loadChapter(
    String chapterId,
    Emitter<StoryForgeState> emit,
  ) async {
    final beats = await listBeats(chapterId);
    if (beats case Err(:final failure)) return emit(_fail(failure));

    final list = (beats as Ok<List<StoryBeat>>).value;
    emit(state.copyWith(beats: list, beatIndex: 0));

    if (list.isEmpty) {
      return emit(state.copyWith(
        status: StoryForgeStatus.ready,
        artifacts: const [],
        provocations: const [],
        draft: '',
      ));
    }

    await _loadBeat(list.first, emit);
  }

  Future<void> _loadBeat(
    StoryBeat beat,
    Emitter<StoryForgeState> emit,
  ) async {
    final artifacts = await listArtifacts(beat.id);
    if (artifacts case Err(:final failure)) return emit(_fail(failure));

    final provocations = await listProvocations(beat.id);
    if (provocations case Err(:final failure)) return emit(_fail(failure));

    emit(
      state.copyWith(
        status: StoryForgeStatus.ready,
        artifacts: (artifacts as Ok<List<VisualArtifact>>).value,
        provocations: (provocations as Ok<List<Provocation>>).value,
        draft: beat.manuscript,
        refusedCount: 0,
      ),
    );
  }

  /// Writes the draft back if it differs from what the beat already holds.
  ///
  /// [emit] is optional because this also runs on the way out of the screen,
  /// after the last event handler has finished — a moment when emitting is
  /// forbidden but losing the final paragraph would still be unforgivable.
  Future<Result<void>?> _commitDraft([Emitter<StoryForgeState>? emit]) async {
    final beat = state.beat;
    if (beat == null) return null;
    if (beat.manuscript == state.draft) return null;

    final saved = await saveManuscript(
      SaveManuscriptInput(beatId: beat.id, manuscript: state.draft),
    );

    if (saved case Ok(:final value) when emit != null) {
      // Keep the in-memory beat in step so a second save is not attempted
      // with the same text.
      final beats = [...state.beats];
      final at = beats.indexWhere((b) => b.id == value.id);
      if (at >= 0) beats[at] = value;
      emit(state.copyWith(beats: beats));
    }
    return saved;
  }

  /// Flushes unsaved work as the screen is dismissed.
  Future<void> flush() => _commitDraft().then((_) {});

  StoryForgeState _fail(Failure failure) =>
      state.copyWith(status: StoryForgeStatus.failure, failure: failure);
}
