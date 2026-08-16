import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../../domain/entities/folder.dart';
import '../../domain/usecases/create_folder.dart';
import '../../domain/usecases/list_folders.dart';

/// # Why the events, the state and the logic share one file
///
/// They are three views of a single conversation: what can be asked of this
/// screen, what it can look like, and how one becomes the other. Split across
/// three files that conversation has to be reassembled in the reader's head.
/// Kept together it can be read straight down, top to bottom, once.

// ---------------------------------------------------------------------------
// What can be asked of this screen
// ---------------------------------------------------------------------------

sealed class WorkspaceEvent extends Equatable {
  const WorkspaceEvent();

  @override
  List<Object?> get props => const [];
}

/// "Show me the index." Sent when the screen appears, and again whenever the
/// user returns to it from deeper in the app, since buffer counts may have
/// changed while they were away.
final class WorkspaceIndexRequested extends WorkspaceEvent {
  const WorkspaceIndexRequested();
}

final class WorkspaceFolderCreated extends WorkspaceEvent {
  const WorkspaceFolderCreated(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

// ---------------------------------------------------------------------------
// What this screen can look like
// ---------------------------------------------------------------------------

/// The four situations the index can be in.
///
/// Naming them as a closed set is what lets the screen handle every case
/// without a stray `else` that quietly renders nothing.
enum WorkspaceStatus { initial, loading, ready, failure }

class WorkspaceState extends Equatable {
  const WorkspaceState({
    this.status = WorkspaceStatus.initial,
    this.folders = const [],
    this.failure,
  });

  final WorkspaceStatus status;
  final List<Folder> folders;
  final Failure? failure;

  /// Printed in the footer as `INDEX: 03 FOLDERS`. Two digits because a
  /// terminal readout should not change width as the number grows.
  String get folderCountLabel =>
      folders.length.toString().padLeft(2, '0');

  WorkspaceState copyWith({
    WorkspaceStatus? status,
    List<Folder>? folders,
    Failure? failure,
  }) =>
      WorkspaceState(
        status: status ?? this.status,
        folders: folders ?? this.folders,
        // A new state deliberately drops the old failure unless one is passed
        // in, so an error message cannot outlive the situation that caused it.
        failure: failure,
      );

  @override
  List<Object?> get props => [status, folders, failure];
}

// ---------------------------------------------------------------------------
// How one becomes the other
// ---------------------------------------------------------------------------

class WorkspaceBloc extends Bloc<WorkspaceEvent, WorkspaceState> {
  WorkspaceBloc({
    required this.listFolders,
    required this.createFolder,
  }) : super(const WorkspaceState()) {
    on<WorkspaceIndexRequested>(_onIndexRequested);
    on<WorkspaceFolderCreated>(_onFolderCreated);
  }

  final ListFolders listFolders;
  final CreateFolder createFolder;

  Future<void> _onIndexRequested(
    WorkspaceIndexRequested event,
    Emitter<WorkspaceState> emit,
  ) async {
    emit(state.copyWith(status: WorkspaceStatus.loading));

    final result = await listFolders(const NoInput());

    emit(
      result.fold(
        onOk: (folders) => state.copyWith(
          status: WorkspaceStatus.ready,
          folders: folders,
        ),
        onErr: (failure) => state.copyWith(
          status: WorkspaceStatus.failure,
          failure: failure,
        ),
      ),
    );
  }

  Future<void> _onFolderCreated(
    WorkspaceFolderCreated event,
    Emitter<WorkspaceState> emit,
  ) async {
    final result = await createFolder(event.name);

    // Rather than splice the new folder into the list by hand, the index is
    // simply asked for again. Storage stays the single source of truth, and
    // the screen can never drift out of step with what is actually on disk.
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
