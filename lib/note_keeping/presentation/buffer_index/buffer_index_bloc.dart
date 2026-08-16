import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/note.dart';
import '../../domain/usecases/create_note.dart';
import '../../domain/usecases/list_notes_in_folder.dart';

// ---------------------------------------------------------------------------
// What can be asked of this screen
// ---------------------------------------------------------------------------

sealed class BufferIndexEvent extends Equatable {
  const BufferIndexEvent();

  @override
  List<Object?> get props => const [];
}

final class BufferIndexRequested extends BufferIndexEvent {
  const BufferIndexRequested();
}

final class BufferCreated extends BufferIndexEvent {
  const BufferCreated(this.title);

  final String title;

  @override
  List<Object?> get props => [title];
}

// ---------------------------------------------------------------------------
// What this screen can look like
// ---------------------------------------------------------------------------

enum BufferIndexStatus { initial, loading, ready, failure }

class BufferIndexState extends Equatable {
  const BufferIndexState({
    this.status = BufferIndexStatus.initial,
    this.notes = const [],
    this.failure,
  });

  final BufferIndexStatus status;
  final List<Note> notes;
  final Failure? failure;

  String get countLabel => notes.length.toString().padLeft(2, '0');

  BufferIndexState copyWith({
    BufferIndexStatus? status,
    List<Note>? notes,
    Failure? failure,
  }) =>
      BufferIndexState(
        status: status ?? this.status,
        notes: notes ?? this.notes,
        failure: failure,
      );

  @override
  List<Object?> get props => [status, notes, failure];
}

// ---------------------------------------------------------------------------
// How one becomes the other
// ---------------------------------------------------------------------------

/// # Why this bloc is built knowing its folder
///
/// A buffer index only exists in the context of one shelf. Handing it the
/// folder at construction, rather than passing the id into every event, makes
/// that permanent relationship visible and removes a whole class of mistake:
/// there is no way to ask this screen for a different folder's contents.
class BufferIndexBloc extends Bloc<BufferIndexEvent, BufferIndexState> {
  BufferIndexBloc({
    required this.folderId,
    required this.listNotes,
    required this.createNote,
  }) : super(const BufferIndexState()) {
    on<BufferIndexRequested>(_onIndexRequested);
    on<BufferCreated>(_onBufferCreated);
  }

  final String folderId;
  final ListNotesInFolder listNotes;
  final CreateNote createNote;

  Future<void> _onIndexRequested(
    BufferIndexRequested event,
    Emitter<BufferIndexState> emit,
  ) async {
    emit(state.copyWith(status: BufferIndexStatus.loading));

    final result = await listNotes(folderId);

    emit(
      result.fold(
        onOk: (notes) =>
            state.copyWith(status: BufferIndexStatus.ready, notes: notes),
        onErr: (failure) => state.copyWith(
          status: BufferIndexStatus.failure,
          failure: failure,
        ),
      ),
    );
  }

  Future<void> _onBufferCreated(
    BufferCreated event,
    Emitter<BufferIndexState> emit,
  ) async {
    final result = await createNote(
      CreateNoteInput(folderId: folderId, title: event.title),
    );

    // Same reasoning as the folder index: after a write, re-read rather than
    // guess at what the list now contains.
    switch (result) {
      case Ok():
        add(const BufferIndexRequested());
      case Err(:final failure):
        emit(
          state.copyWith(status: BufferIndexStatus.failure, failure: failure),
        );
    }
  }
}
