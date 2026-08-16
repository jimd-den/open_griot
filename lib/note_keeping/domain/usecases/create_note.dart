import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/note.dart';
import '../repositories/note_keeping_repository.dart';

/// What must be known to start a new buffer.
///
/// # Why a small class instead of two loose arguments
///
/// Every use case in this app is called the same way — one input, one result.
/// That uniformity is what allows them to be listed, logged and tested
/// interchangeably, and it costs only this: an occasional tiny class whose
/// field names double as documentation at the call site.
class CreateNoteInput {
  const CreateNoteInput({required this.folderId, required this.title});

  final String folderId;
  final String title;
}

final class CreateNote implements UseCase<Note, CreateNoteInput> {
  const CreateNote(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<Note>> call(CreateNoteInput input) {
    final title = input.title.trim();

    if (title.isEmpty) {
      return Future.value(
        const Err(StorageFailure('A buffer needs a name.')),
      );
    }

    return _repository.createNote(folderId: input.folderId, title: title);
  }
}
