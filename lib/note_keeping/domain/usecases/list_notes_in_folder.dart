import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/note.dart';
import '../repositories/note_keeping_repository.dart';

/// Every buffer sitting on one shelf.
final class ListNotesInFolder implements UseCase<List<Note>, String> {
  const ListNotesInFolder(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<List<Note>>> call(String folderId) =>
      _repository.loadNotes(folderId);
}
