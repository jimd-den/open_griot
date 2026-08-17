import '../../../foundation/result.dart';
import '../entities/folder.dart';
import '../entities/note.dart';

/// Reading and writing the workspace tree.
///
/// Every method that takes a location takes it as a nullable id, where `null`
/// means home. That is the whole of the nesting rule: there is no separate
/// "list the root" call to forget to keep in step with the nested one.
abstract interface class NoteKeepingRepository {
  Future<Result<List<Folder>>> loadFolders(String? parentId);

  Future<Result<Folder>> createFolder({
    required String? parentId,
    required String name,
  });

  Future<Result<List<Note>>> loadNotes(String? folderId);

  Future<Result<Note>> createNote({
    required String? folderId,
    required String title,
  });

  Future<Result<Note>> saveNoteBody({
    required String noteId,
    required String body,
  });

  /// Every buffer in the workspace, at any depth.
  ///
  /// Used to resolve `[[wiki links]]`, which name a buffer without saying
  /// where it lives — the whole point being that a link does not have to know.
  Future<Result<List<Note>>> loadAllNotes();

  /// Counts everything inside [folderId], however deep.
  ///
  /// Read before a delete so the confirmation can say what will actually go.
  Future<Result<FolderSubtree>> inspectFolder(String folderId);

  Future<Result<void>> deleteNote(String noteId);

  /// Deletes a folder and everything under it, returning the ids of the
  /// buffers that were removed so their debris elsewhere can be cleared.
  Future<Result<List<String>>> deleteFolder(String folderId);
}

/// What is inside a folder, counted recursively.
class FolderSubtree {
  const FolderSubtree({required this.folderCount, required this.bufferCount});

  static const FolderSubtree empty =
      FolderSubtree(folderCount: 0, bufferCount: 0);

  final int folderCount;
  final int bufferCount;

  bool get isEmpty => folderCount == 0 && bufferCount == 0;

  /// `2 FOLDERS AND 7 BUFFERS` — the phrase the confirmation is built from.
  String get description {
    final parts = <String>[
      if (folderCount > 0)
        '$folderCount FOLDER${folderCount == 1 ? '' : 'S'}',
      if (bufferCount > 0)
        '$bufferCount BUFFER${bufferCount == 1 ? '' : 'S'}',
    ];
    if (parts.isEmpty) return 'NOTHING';
    if (parts.length == 1) return parts.single;
    return parts.join(' AND ');
  }
}
