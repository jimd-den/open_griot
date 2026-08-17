import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../repositories/note_keeping_repository.dart';

/// Counts what a folder holds, so the delete confirmation can name it.
final class InspectFolder implements UseCase<FolderSubtree, String> {
  const InspectFolder(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<FolderSubtree>> call(String folderId) =>
      _repository.inspectFolder(folderId);
}
