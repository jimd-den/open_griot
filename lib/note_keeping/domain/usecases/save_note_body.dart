import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/note.dart';
import '../repositories/note_keeping_repository.dart';

class SaveNoteBodyInput {
  const SaveNoteBodyInput({required this.noteId, required this.body});

  final String noteId;
  final String body;
}

/// Commit the current text of a buffer to storage.
///
/// # Why there is no save button anywhere in this app
///
/// A terminal buffer does not ask permission to remember what you typed. The
/// editor calls this shortly after you stop typing, so work is never lost and
/// the user is never asked to think about the difference between what is on
/// screen and what is on disk.
final class SaveNoteBody implements UseCase<Note, SaveNoteBodyInput> {
  const SaveNoteBody(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<Note>> call(SaveNoteBodyInput input) =>
      _repository.saveNoteBody(noteId: input.noteId, body: input.body);
}
