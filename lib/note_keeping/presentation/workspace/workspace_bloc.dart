import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/folder.dart';
import '../../domain/entities/note.dart';
import '../../domain/usecases/create_folder.dart';
import '../../domain/usecases/create_note.dart';
import '../../domain/repositories/note_keeping_repository.dart';
import '../../domain/usecases/delete_buffer.dart';
import '../../domain/usecases/inspect_folder.dart';
import '../../domain/usecases/list_folders.dart';
import '../../domain/usecases/list_notes_in_folder.dart';

sealed class WorkspaceEvent extends Equatable {
  const WorkspaceEvent();

  @override
  List<Object?> get props => const [];
}

final class WorkspaceIndexRequested extends WorkspaceEvent {
  const WorkspaceIndexRequested();
}

final class WorkspaceFolderCreated extends WorkspaceEvent {
  const WorkspaceFolderCreated(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

final class WorkspaceBufferCreated extends WorkspaceEvent {
  const WorkspaceBufferCreated(this.title);

  final String title;

  @override
  List<Object?> get props => [title];
}

final class WorkspaceFolderDeleted extends WorkspaceEvent {
  const WorkspaceFolderDeleted(this.folderId);

  final String folderId;

  @override
  List<Object?> get props => [folderId];
}

final class WorkspaceBufferDeleted extends WorkspaceEvent {
  const WorkspaceBufferDeleted(this.noteId);

  final String noteId;

  @override
  List<Object?> get props => [noteId];
}

enum WorkspaceStatus { initial, loading, ready, failure }

class WorkspaceState extends Equatable {
  const WorkspaceState({
    this.status = WorkspaceStatus.initial,
    this.folders = const [],
    this.notes = const [],
    this.failure,
  });

  final WorkspaceStatus status;
  final List<Folder> folders;
  final List<Note> notes;
  final Failure? failure;

  bool get isEmpty => folders.isEmpty && notes.isEmpty;

  /// `02 DIRS · 05 BUFFERS` — the footer's tally of what is on screen.
  String get indexLabel =>
      '${folders.length.toString().padLeft(2, '0')} DIRS · '
      '${notes.length.toString().padLeft(2, '0')} BUFFERS';

  WorkspaceState copyWith({
    WorkspaceStatus? status,
    List<Folder>? folders,
    List<Note>? notes,
    Failure? failure,
  }) =>
      WorkspaceState(
        status: status ?? this.status,
        folders: folders ?? this.folders,
        notes: notes ?? this.notes,
        failure: failure,
      );

  @override
  List<Object?> get props => [status, folders, notes, failure];
}

/// Drives one level of the workspace tree.
///
/// # Why the trail is carried instead of looked up
///
/// The breadcrumb could be rebuilt on every load by walking each folder's
/// parent back to home. But the writer *got here* by tapping through those
/// folders, so the navigator stack already holds the exact path — and one bloc
/// per level, each handed the trail that led to it, keeps the path and the
/// back button describing the same journey by construction.
class WorkspaceBloc extends Bloc<WorkspaceEvent, WorkspaceState> {
  WorkspaceBloc({
    required this.trail,
    required this.listFolders,
    required this.listNotes,
    required this.createFolder,
    required this.createNote,
    required this.deleteFolder,
    required this.deleteBuffer,
    required this.inspectFolderUseCase,
  }) : super(const WorkspaceState()) {
    on<WorkspaceIndexRequested>(_onIndexRequested);
    on<WorkspaceFolderCreated>(_onFolderCreated);
    on<WorkspaceBufferCreated>(_onBufferCreated);
    on<WorkspaceFolderDeleted>(_onFolderDeleted);
    on<WorkspaceBufferDeleted>(_onBufferDeleted);
  }

  /// Home first, then each folder tapped to get here. Empty at home.
  final List<Folder> trail;

  final ListFolders listFolders;
  final ListNotesInFolder listNotes;
  final CreateFolder createFolder;
  final CreateNote createNote;
  final DeleteFolder deleteFolder;
  final DeleteBuffer deleteBuffer;
  final InspectFolder inspectFolderUseCase;

  /// Counts a folder's contents for the delete confirmation.
  ///
  /// A query, not an event: nothing about the screen changes by asking, and
  /// routing it through state would mean the dialog had to wait for a rebuild
  /// to learn what it is about to destroy.
  ///
  /// A failed count reads as empty — the confirmation then says less than it
  /// might have, which is better than refusing to let a folder be deleted
  /// because its contents could not be tallied.
  Future<FolderSubtree> inspectFolder(String folderId) async =>
      (await inspectFolderUseCase(folderId)).fold(
        onOk: (subtree) => subtree,
        onErr: (_) => FolderSubtree.empty,
      );

  /// The folder being shown, or null at home.
  Folder? get here => trail.isEmpty ? null : trail.last;

  String? get parentId => here?.id;

  bool get isAtHome => trail.isEmpty;

  /// `/` at home, `/DRAFTS/CHAPTER_01/` further in.
  String get path =>
      trail.isEmpty ? '/' : '/${trail.map((f) => f.name).join('/')}/';

  Future<void> _onIndexRequested(
    WorkspaceIndexRequested event,
    Emitter<WorkspaceState> emit,
  ) async {
    emit(state.copyWith(status: WorkspaceStatus.loading));

    // A level is its folders *and* its buffers — the screen has no state in
    // which it shows one without the other, so neither is emitted until both
    // have arrived.
    final folders = await listFolders(parentId);
    if (folders case Err(:final failure)) {
      emit(state.copyWith(status: WorkspaceStatus.failure, failure: failure));
      return;
    }

    final notes = await listNotes(parentId);
    if (notes case Err(:final failure)) {
      emit(state.copyWith(status: WorkspaceStatus.failure, failure: failure));
      return;
    }

    emit(
      state.copyWith(
        status: WorkspaceStatus.ready,
        folders: (folders as Ok<List<Folder>>).value,
        notes: (notes as Ok<List<Note>>).value,
      ),
    );
  }

  Future<void> _onFolderCreated(
    WorkspaceFolderCreated event,
    Emitter<WorkspaceState> emit,
  ) async {
    final result = await createFolder(
      CreateFolderInput(parentId: parentId, name: event.name),
    );
    switch (result) {
      case Ok():
        add(const WorkspaceIndexRequested());
      case Err(:final failure):
        emit(
          state.copyWith(status: WorkspaceStatus.failure, failure: failure),
        );
    }
  }

  Future<void> _onBufferCreated(
    WorkspaceBufferCreated event,
    Emitter<WorkspaceState> emit,
  ) async {
    final result = await createNote(
      CreateNoteInput(folderId: parentId, title: event.title),
    );
    switch (result) {
      case Ok():
        add(const WorkspaceIndexRequested());
      case Err(:final failure):
        emit(
          state.copyWith(status: WorkspaceStatus.failure, failure: failure),
        );
    }
  }

  Future<void> _onFolderDeleted(
    WorkspaceFolderDeleted event,
    Emitter<WorkspaceState> emit,
  ) async {
    final result = await deleteFolder(event.folderId);
    switch (result) {
      case Ok():
        add(const WorkspaceIndexRequested());
      case Err(:final failure):
        emit(
          state.copyWith(status: WorkspaceStatus.failure, failure: failure),
        );
    }
  }

  Future<void> _onBufferDeleted(
    WorkspaceBufferDeleted event,
    Emitter<WorkspaceState> emit,
  ) async {
    final result = await deleteBuffer(event.noteId);
    switch (result) {
      case Ok():
        add(const WorkspaceIndexRequested());
      case Err(:final failure):
        emit(
          state.copyWith(status: WorkspaceStatus.failure, failure: failure),
        );
    }
  }
}
