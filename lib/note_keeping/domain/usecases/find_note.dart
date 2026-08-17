import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/note.dart';
import '../repositories/note_keeping_repository.dart';

/// Finds one buffer by id, wherever it lives.
///
/// Returns `Ok(null)` rather than a failure when nothing matches: following a
/// link to a buffer that has since been deleted is a dead end, not an error
/// worth interrupting the writer over.
final class FindNote implements UseCase<Note?, String> {
  const FindNote(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<Note?>> call(String noteId) async {
    final all = await _repository.loadAllNotes();
    return all.map((notes) {
      for (final note in notes) {
        if (note.id == noteId) return note;
      }
      return null;
    });
  }
}
