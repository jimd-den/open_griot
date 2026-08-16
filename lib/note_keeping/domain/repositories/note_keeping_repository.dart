import '../../../foundation/result.dart';
import '../entities/folder.dart';
import '../entities/note.dart';

/// # Why this is a promise rather than a thing
///
/// This file describes everything the app needs a notebook to be able to do,
/// and says nothing at all about how. There is no mention of files, of
/// databases, of encoding.
///
/// That silence is the point. The screens and use cases are written against
/// this promise, so the storage underneath can be swapped — to a cloud, to a
/// real database, to a fake one used in tests — without a single line above
/// this file changing.
abstract interface class NoteKeepingRepository {
  /// Every shelf on the home index, each already knowing how full it is.
  Future<Result<List<Folder>>> loadFolders();

  Future<Result<Folder>> createFolder(String name);

  /// Buffers on one shelf, newest activity first.
  Future<Result<List<Note>>> loadNotes(String folderId);

  Future<Result<Note>> createNote({
    required String folderId,
    required String title,
  });

  /// Persist edited text. Separated from [createNote] because saving happens
  /// constantly while typing, and should stay as cheap as possible.
  Future<Result<Note>> saveNoteBody({
    required String noteId,
    required String body,
  });
}
