import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/folder.dart';
import '../repositories/note_keeping_repository.dart';

/// Fetch every shelf for the home index.
///
/// # Why such a thin wrapper is worth its own file
///
/// Today this only forwards a call. But the home screen depends on *this*
/// name, not on the repository, so when listing later needs to hide archived
/// shelves or sort by recent use, that rule lands here — in the layer that
/// owns product decisions — and both the screen and the storage stay untouched.
final class ListFolders implements UseCase<List<Folder>, NoInput> {
  const ListFolders(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<List<Folder>>> call(NoInput input) => _repository.loadFolders();
}
