import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/folder.dart';
import '../repositories/note_keeping_repository.dart';

/// Lists the folders directly inside [parentId] — or at home, when it is null.
final class ListFolders implements UseCase<List<Folder>, String?> {
  const ListFolders(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<List<Folder>>> call(String? parentId) =>
      _repository.loadFolders(parentId);
}
