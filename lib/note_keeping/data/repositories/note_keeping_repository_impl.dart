import 'dart:math';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/folder.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_keeping_repository.dart';
import '../datasources/note_keeping_local_data_source.dart';
import '../models/folder_model.dart';
import '../models/note_model.dart';

/// # Why this class is the seam of the whole feature
///
/// Above it, the app deals in folders, buffers and results. Below it, there
/// are string keys and text blobs that may fail to parse. This class is where
/// those two worlds are introduced to each other.
///
/// It does three jobs and no others: translate between models and entities,
/// turn any thrown disaster into a [Failure] the screen can print, and hold
/// the small amount of bookkeeping that neither side should own — such as
/// tallying how many buffers sit on each shelf.
class NoteKeepingRepositoryImpl implements NoteKeepingRepository {
  NoteKeepingRepositoryImpl(this._local);

  final NoteKeepingLocalDataSource _local;
  final Random _random = Random();

  /// Identifiers pair the current moment with a pinch of randomness. The
  /// timestamp keeps them roughly ordered and readable while debugging; the
  /// random tail stops two buffers created in the same millisecond from
  /// claiming the same identity.
  String _newId(String prefix) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return '$prefix-$stamp-$salt';
  }

  /// Every method below is a variation on "try, and if the ground gives way,
  /// say so in words". Funnelling them all through one helper is what keeps
  /// the actual logic of each method down to a couple of readable lines.
  Future<Result<T>> _guard<T>(
    Future<T> Function() work, {
    required String whenFailed,
  }) async {
    try {
      return Ok(await work());
    } catch (error) {
      return Err(StorageFailure('$whenFailed ($error)'));
    }
  }

  @override
  Future<Result<List<Folder>>> loadFolders() => _guard(
        () async {
          final folders = await _local.readFolders();
          final notes = await _local.readNotes();

          // Counting here, rather than storing the number, means the index
          // can never show a stale figure — the tally is derived from the
          // buffers themselves each time it is asked for.
          return folders
              .map(
                (folder) => folder.toEntity(
                  bufferCount:
                      notes.where((n) => n.folderId == folder.id).length,
                ),
              )
              .toList(growable: false);
        },
        whenFailed: 'Could not read the folder index.',
      );

  @override
  Future<Result<Folder>> createFolder(String name) => _guard(
        () async {
          final folders = await _local.readFolders();
          final created = FolderModel(id: _newId('fld'), name: name);

          await _local.writeFolders([...folders, created]);

          // A brand new shelf is empty by definition, so there is nothing to
          // count.
          return created.toEntity(bufferCount: 0);
        },
        whenFailed: 'Could not create the folder.',
      );

  @override
  Future<Result<List<Note>>> loadNotes(String folderId) => _guard(
        () async {
          final notes = await _local.readNotes();

          final mine = notes
              .where((n) => n.folderId == folderId)
              .map((n) => n.toEntity())
              .toList();

          // Most recently touched first: the buffer you were just working in
          // is the one you are most likely to want next.
          mine.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return mine;
        },
        whenFailed: 'Could not read this folder.',
      );

  @override
  Future<Result<Note>> createNote({
    required String folderId,
    required String title,
  }) =>
      _guard(
        () async {
          final notes = await _local.readNotes();

          final created = NoteModel(
            id: _newId('buf'),
            folderId: folderId,
            title: title,
            body: '',
            updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
          );

          await _local.writeNotes([...notes, created]);
          return created.toEntity();
        },
        whenFailed: 'Could not create the buffer.',
      );

  @override
  Future<Result<Note>> saveNoteBody({
    required String noteId,
    required String body,
  }) =>
      _guard(
        () async {
          final notes = await _local.readNotes();

          // Locating the buffer before rewriting the list turns "it vanished"
          // into a clear sentence, instead of a confusing crash halfway
          // through a save.
          if (!notes.any((n) => n.id == noteId)) {
            throw StateError('buffer $noteId is no longer on disk');
          }

          late NoteModel saved;

          final updated = notes.map((note) {
            if (note.id != noteId) return note;

            saved = NoteModel(
              id: note.id,
              folderId: note.folderId,
              title: note.title,
              body: body,
              // Every save re-stamps the time, which is what keeps the buffer
              // list ordered by genuine activity rather than creation date.
              updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
            );
            return saved;
          }).toList(growable: false);

          await _local.writeNotes(updated);
          return saved.toEntity();
        },
        whenFailed: 'Could not save the buffer.',
      );
}
