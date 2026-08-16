import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/folder.dart';
import '../repositories/note_keeping_repository.dart';

/// Add a new shelf to the index.
final class CreateFolder implements UseCase<Folder, String> {
  const CreateFolder(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<Folder>> call(String rawName) async {
    // Folder names are displayed as paths — `/VOXEL_CORE/` — so they are
    // normalised the moment they enter the app rather than at every place
    // they are drawn. One rule, applied once, at the door.
    final name = rawName.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');

    if (name.isEmpty) {
      return const Err(StorageFailure('A folder needs a name.'));
    }

    return _repository.createFolder(name);
  }
}
