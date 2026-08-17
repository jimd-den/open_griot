import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/note.dart';
import '../repositories/note_keeping_repository.dart';

class CreateNoteInput {
  const CreateNoteInput({required this.folderId, required this.title});

  /// Where the new buffer goes — null for home.
  final String? folderId;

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
