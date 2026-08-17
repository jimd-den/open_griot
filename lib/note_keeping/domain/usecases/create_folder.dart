import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/folder.dart';
import '../repositories/note_keeping_repository.dart';

class CreateFolderInput {
  const CreateFolderInput({required this.parentId, required this.name});

  /// Where the new folder goes — null for home.
  final String? parentId;

  final String name;
}

final class CreateFolder implements UseCase<Folder, CreateFolderInput> {
  const CreateFolder(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<Folder>> call(CreateFolderInput input) async {
    final name =
        input.name.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');
    if (name.isEmpty) {
      return const Err(StorageFailure('A folder needs a name.'));
    }
    return _repository.createFolder(parentId: input.parentId, name: name);
  }
}
