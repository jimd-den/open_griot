import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../api_credentials/domain/usecases/read_credentials.dart';
import '../../../artifact_import/domain/usecases/import_artifact.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../../../note_keeping/domain/entities/note.dart';
import '../../../note_keeping/domain/entities/buffer_link.dart';
import '../../../note_keeping/domain/usecases/create_note.dart';
import '../../../note_keeping/domain/usecases/find_note.dart';
import '../../../note_keeping/domain/usecases/resolve_buffer_links.dart';
import '../../../note_keeping/domain/usecases/save_note_body.dart';
import '../../domain/entities/extracted_atom.dart';
import '../../domain/entities/pipe_spec.dart';
import '../../domain/usecases/run_extraction_pipeline.dart';

// ---------------------------------------------------------------------------
// What can be asked of this screen
// ---------------------------------------------------------------------------

sealed class PipelineEvent extends Equatable {
  const PipelineEvent();

  @override
  List<Object?> get props => const [];
}

/// Sent on arrival, and again on return from the key panel, so a key entered
/// mid-session takes effect without restarting anything.
final class PipelineOpened extends PipelineEvent {
  const PipelineOpened();
}

final class PipelineStageSelected extends PipelineEvent {
  const PipelineStageSelected(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

final class PipelineSourceEdited extends PipelineEvent {
  const PipelineSourceEdited(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// Fired by the bloc's own timer once typing has paused. It is a real event
/// rather than a private method so that saving shows up in the same stream as
/// everything else — one place to watch when something goes wrong.
final class PipelineSaveDue extends PipelineEvent {
  const PipelineSaveDue();
}

final class PipelineRunRequested extends PipelineEvent {
  const PipelineRunRequested();
}

/// "Fill this buffer from a file on my device."
final class PipelineArtifactRequested extends PipelineEvent {
  const PipelineArtifactRequested();
}

/// Re-resolve the `[[wiki links]]` in the buffer.
///
/// Fired on open and whenever typing settles, on the same pause as the save —
/// resolving on every keystroke would mean re-reading every buffer in the
/// workspace to render a link the writer is still halfway through typing.
final class PipelineLinksResolved extends PipelineEvent {
  const PipelineLinksResolved();
}

// ---------------------------------------------------------------------------
// What this screen can look like
// ---------------------------------------------------------------------------

enum PipelineStatus { idle, piping, complete, failure }

class PipelineState extends Equatable {
  const PipelineState({
    required this.note,
    required this.sourceText,
    this.credentials = PipeCredentials.empty,
    this.stageIndex = 0,
    this.atoms = const [],
    this.stdout = const [],
    this.status = PipelineStatus.idle,
    this.importCount = 0,
    this.links = const [],
    this.failure,
  });

  final Note note;

  /// The live text in the editor. Held separately from `note.body` because
  /// for a second or two after each keystroke the two legitimately differ —
  /// the screen shows what was typed, the note holds what was saved.
  final String sourceText;

  final PipeCredentials credentials;
  final int stageIndex;
  final List<ExtractedAtom> atoms;

  /// The scrolling log at the bottom of the screen. Kept as plain strings
  /// because that is exactly what it is: lines a terminal printed.
  final List<String> stdout;

  final PipelineStatus status;

  /// How many artifacts have been imported into this buffer during this
  /// visit.
  ///
  /// # Why a counter, of all things
  ///
  /// An import is the one moment when text has to flow *backwards*, from the
  /// application into the text field — every other change originates at the
  /// keyboard. The editor watches this number, and when it ticks it knows to
  /// adopt the new contents. Without a marker it would have to guess by
  /// comparing strings, and would then reset the cursor every time the two
  /// briefly matched.
  final int importCount;

  /// Outgoing `[[...]]` links found in the body, resolved where possible.
  ///
  /// Recomputed on a pause in typing rather than held in sync with the text,
  /// because resolving means reading every buffer in the workspace — cheap
  /// once a second, absurd once a character.
  final List<BufferLink> links;

  final Failure? failure;

  /// The command as it will be shown in the conduit rack. Recomputed from the
  /// current state rather than stored, so it can never describe a pipe that
  /// is no longer the one configured.
  PipeSpec get spec => PipeSpec.extraction(
        bufferName: note.title,
        modelHandle: credentials.handle,
      );

  /// A run needs a key and something to run on. The button asks this rather
  /// than working it out itself, so the rule is stated once.
  bool get canRun =>
      status != PipelineStatus.piping &&
      credentials.isUsable &&
      sourceText.trim().isNotEmpty;

  PipelineState copyWith({
    Note? note,
    String? sourceText,
    PipeCredentials? credentials,
    int? stageIndex,
    List<ExtractedAtom>? atoms,
    List<String>? stdout,
    PipelineStatus? status,
    int? importCount,
    List<BufferLink>? links,
    Failure? failure,
  }) =>
      PipelineState(
        note: note ?? this.note,
        sourceText: sourceText ?? this.sourceText,
        credentials: credentials ?? this.credentials,
        stageIndex: stageIndex ?? this.stageIndex,
        atoms: atoms ?? this.atoms,
        stdout: stdout ?? this.stdout,
        status: status ?? this.status,
        importCount: importCount ?? this.importCount,
        links: links ?? this.links,
        failure: failure,
      );

  @override
  List<Object?> get props => [
        note,
        sourceText,
        credentials,
        stageIndex,
        atoms,
        stdout,
        status,
        importCount,
        links,
        failure,
      ];
}

// ---------------------------------------------------------------------------
// How one becomes the other
// ---------------------------------------------------------------------------

class PipelineBloc extends Bloc<PipelineEvent, PipelineState> {
  PipelineBloc({
    required Note note,
    required this.saveNoteBody,
    required this.readCredentials,
    required this.runExtraction,
    required this.importArtifact,
    required this.resolveLinks,
    required this.findNote,
    required this.createNote,
  }) : super(PipelineState(note: note, sourceText: note.body)) {
    on<PipelineOpened>(_onOpened);
    on<PipelineStageSelected>(_onStageSelected);
    on<PipelineSourceEdited>(_onSourceEdited);
    on<PipelineSaveDue>(_onSaveDue);
    on<PipelineRunRequested>(_onRunRequested);
    on<PipelineArtifactRequested>(_onArtifactRequested);
    on<PipelineLinksResolved>(_onLinksResolved);
  }

  // # Why this bloc reaches into another feature
  //
  // The pipeline screen edits a buffer *and* pipes it. Those are two features
  // meeting, and this is the honest place for them to meet: at the top, in a
  // screen that openly asks for both capabilities. The alternative — teaching
  // the notebook about models, or the pipe about storage — would tangle two
  // things that are currently free to change apart.
  final SaveNoteBody saveNoteBody;
  final ReadCredentials readCredentials;
  final RunExtractionPipeline runExtraction;
  final ImportArtifact importArtifact;
  final ResolveBufferLinks resolveLinks;
  final FindNote findNote;
  final CreateNote createNote;

  /// The buffer a resolved link points at, or null if it has since gone.
  ///
  /// A query rather than an event: the answer decides whether to navigate, and
  /// nothing on this screen changes either way.
  Future<Note?> followLink(String targetId) async =>
      (await findNote(targetId)).fold(onOk: (note) => note, onErr: (_) => null);

  /// Makes the buffer an unresolved link named, beside the one linking to it.
  ///
  /// Same folder as the current buffer — including home, when that is where
  /// this one lives. A link written while drafting belongs next to the draft.
  Future<Note?> createLinkedBuffer(String label) async =>
      (await createNote(
        CreateNoteInput(folderId: state.note.folderId, title: label),
      ))
          .fold(onOk: (note) => note, onErr: (_) => null);

  Timer? _saveTimer;

  /// Long enough that a save is not attempted between two words, short enough
  /// that nothing meaningful is lost if the app is killed mid-thought.
  static const Duration _typingPause = Duration(milliseconds: 700);

  @override
  Future<void> close() {
    // A timer outliving its bloc would fire into a closed stream and crash.
    _saveTimer?.cancel();
    return super.close();
  }

  Future<void> _onOpened(
    PipelineOpened event,
    Emitter<PipelineState> emit,
  ) async {
    final result = await readCredentials(const NoInput());

    emit(
      result.fold(
        onOk: (credentials) => state.copyWith(credentials: credentials),
        onErr: (failure) =>
            state.copyWith(status: PipelineStatus.failure, failure: failure),
      ),
    );

    add(const PipelineLinksResolved());
  }

  Future<void> _onLinksResolved(
    PipelineLinksResolved event,
    Emitter<PipelineState> emit,
  ) async {
    final resolved = await resolveLinks(state.sourceText);

    // A link bar that could not be built is not worth an error banner over the
    // buffer — the prose is unaffected either way, and the bar reappears on
    // the next pause in typing.
    if (resolved case Ok(:final value)) {
      emit(state.copyWith(links: value));
    }
  }

  void _onStageSelected(
    PipelineStageSelected event,
    Emitter<PipelineState> emit,
  ) {
    emit(state.copyWith(stageIndex: event.index));
  }

  void _onSourceEdited(
    PipelineSourceEdited event,
    Emitter<PipelineState> emit,
  ) {
    emit(
      state.copyWith(
        sourceText: event.text,
        // Editing clears a previous fault. The error described the buffer as
        // it was a moment ago; leaving the warning up while the user fixes
        // the very thing it complained about would be nagging, not helping.
        status: state.status == PipelineStatus.failure
            ? PipelineStatus.idle
            : state.status,
      ),
    );

    // Each keystroke pushes the save further away. Writing on every character
    // would hammer the disk; waiting for a pause writes once per thought.
    _saveTimer?.cancel();
    _saveTimer = Timer(_typingPause, () {
      if (isClosed) return;
      add(const PipelineSaveDue());
      // The same pause that is long enough to save is long enough to have
      // finished typing a link.
      add(const PipelineLinksResolved());
    });
  }

  Future<void> _onSaveDue(
    PipelineSaveDue event,
    Emitter<PipelineState> emit,
  ) async {
    final result = await saveNoteBody(
      SaveNoteBodyInput(noteId: state.note.id, body: state.sourceText),
    );

    emit(
      result.fold(
        // The saved note replaces the one in state so its timestamp and size
        // stay honest, but the editor's own text is left alone — the user may
        // well have typed more while the write was in flight.
        onOk: (saved) => state.copyWith(note: saved),
        onErr: (failure) =>
            state.copyWith(status: PipelineStatus.failure, failure: failure),
      ),
    );
  }

  Future<void> _onArtifactRequested(
    PipelineArtifactRequested event,
    Emitter<PipelineState> emit,
  ) async {
    final result = await importArtifact(const NoInput());

    switch (result) {
      // Nothing chosen. The user backed out, so the buffer is left exactly as
      // they left it and no message is shown.
      case Ok(value: null):
        return;

      case Ok(:final value?):
        // The file is appended rather than substituted. Whatever the user had
        // already written is theirs, and an import should never be able to
        // quietly destroy it.
        final joined = state.sourceText.trim().isEmpty
            ? value.text
            : '${state.sourceText.trimRight()}\n\n${value.text}';

        emit(
          state.copyWith(
            sourceText: joined,
            status: PipelineStatus.idle,
            importCount: state.importCount + 1,
            stdout: [
              ...state.stdout,
              '<< ${value.name} (${value.text.length} chars)',
            ],
          ),
        );

        // Imported text is committed at once. It arrived in one movement, not
        // by typing, so there is no pause in the keystrokes to wait for.
        add(const PipelineSaveDue());

      case Err(:final failure):
        emit(
          state.copyWith(
            status: PipelineStatus.failure,
            failure: failure,
            stdout: [...state.stdout, '!! ${failure.code}: ${failure.message}'],
          ),
        );
    }
  }

  Future<void> _onRunRequested(
    PipelineRunRequested event,
    Emitter<PipelineState> emit,
  ) async {
    if (!state.canRun) return;

    emit(
      state.copyWith(
        status: PipelineStatus.piping,
        // The previous run's atoms are cleared immediately. Leaving them on
        // screen beside a live progress indicator would invite the user to
        // read stale results as new ones.
        atoms: const [],
        stdout: [...state.stdout, '\$ ${state.spec.commandLine}'],
      ),
    );

    final result = await runExtraction(
      RunExtractionPipelineInput(
        sourceText: state.sourceText,
        credentials: state.credentials,
      ),
    );

    emit(
      result.fold(
        onOk: (atoms) => state.copyWith(
          status: PipelineStatus.complete,
          atoms: atoms,
          stageIndex: 1,
          stdout: [
            ...state.stdout,
            '=> ok: ${atoms.length} atom${atoms.length == 1 ? '' : 's'}',
          ],
        ),
        onErr: (failure) => state.copyWith(
          status: PipelineStatus.failure,
          failure: failure,
          stdout: [...state.stdout, '!! ${failure.code}: ${failure.message}'],
        ),
      ),
    );
  }
}
