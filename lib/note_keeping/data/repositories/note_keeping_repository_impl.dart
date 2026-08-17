import 'dart:math';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/folder.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_keeping_repository.dart';
import '../datasources/note_keeping_local_data_source.dart';
import '../models/folder_model.dart';
import '../models/note_model.dart';

class NoteKeepingRepositoryImpl implements NoteKeepingRepository {
  NoteKeepingRepositoryImpl(this._local);

  final NoteKeepingLocalDataSource _local;
  final Random _random = Random();

  /// The migration, started at most once.
  ///
  /// Held as a future rather than a bool so that two screens loading at the
  /// same moment wait on the same run instead of racing to rewrite storage.
  Future<void>? _migration;

  Future<void> _ensureMigrated() => _migration ??= _local.migrate();

  String _newId(String prefix) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return '$prefix-$stamp-$salt';
  }

  Future<Result<T>> _guard<T>(
    Future<T> Function() work, {
    required String whenFailed,
  }) async {
    try {
      await _ensureMigrated();
      return Ok(await work());
    } catch (error) {
      return Err(StorageFailure('$whenFailed ($error)'));
    }
  }

  @override
  Future<Result<List<Folder>>> loadFolders(String? parentId) => _guard(
        () async {
          final folders = await _local.readFolders();
          final notes = await _local.readNotes();

          final here = folders.where((f) => f.parentId == parentId).map(
                (folder) => folder.toEntity(
                  bufferCount:
                      notes.where((n) => n.folderId == folder.id).length,
                  folderCount:
                      folders.where((f) => f.parentId == folder.id).length,
                ),
              );

          final sorted = here.toList()
            ..sort((a, b) => a.name.compareTo(b.name));
          return List<Folder>.unmodifiable(sorted);
        },
        whenFailed: 'Could not read the folder index.',
      );

  @override
  Future<Result<Folder>> createFolder({
    required String? parentId,
    required String name,
  }) =>
      _guard(
        () async {
          final folders = await _local.readFolders();

          if (parentId != null && !folders.any((f) => f.id == parentId)) {
            throw StateError('folder $parentId is no longer on disk');
          }

          final clashes = folders
              .any((f) => f.parentId == parentId && f.name == name);
          if (clashes) {
            throw StateError('a folder called $name is already here');
          }

          final created =
              FolderModel(id: _newId('fld'), parentId: parentId, name: name);
          await _local.writeFolders([...folders, created]);
          return created.toEntity(bufferCount: 0, folderCount: 0);
        },
        whenFailed: 'Could not create the folder.',
      );

  @override
  Future<Result<List<Note>>> loadNotes(String? folderId) => _guard(
        () async {
          final notes = await _local.readNotes();
          final mine = notes
              .where((n) => n.folderId == folderId)
              .map((n) => n.toEntity())
              .toList();
          mine.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return List<Note>.unmodifiable(mine);
        },
        whenFailed: 'Could not read this folder.',
      );

  @override
  Future<Result<Note>> createNote({
    required String? folderId,
    required String title,
  }) =>
      _guard(
        () async {
          if (folderId != null) {
            final folders = await _local.readFolders();
            if (!folders.any((f) => f.id == folderId)) {
              throw StateError('folder $folderId is no longer on disk');
            }
          }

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
          if (!notes.any((n) => n.id == noteId)) {
            throw StateError('buffer $noteId is no longer on disk');
          }
          late NoteModel saved;
          final updated = notes.map((note) {
            if (note.id != noteId) return note;
            saved = note.copyWith(
              body: body,
              updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
            );
            return saved;
          }).toList(growable: false);
          await _local.writeNotes(updated);
          return saved.toEntity();
        },
        whenFailed: 'Could not save the buffer.',
      );

  @override
  Future<Result<List<Note>>> loadAllNotes() => _guard(
        () async {
          final notes = await _local.readNotes();
          return List<Note>.unmodifiable(notes.map((n) => n.toEntity()));
        },
        whenFailed: 'Could not read the workspace.',
      );

  @override
  Future<Result<FolderSubtree>> inspectFolder(String folderId) => _guard(
        () async {
          final folders = await _local.readFolders();
          final notes = await _local.readNotes();
          final ids = _descendantsOf(folderId, folders);
          return FolderSubtree(
            // The folder itself is not counted — the confirmation names it
            // already, and counting it would read as one folder too many.
            folderCount: ids.length - 1,
            bufferCount:
                notes.where((n) => ids.contains(n.folderId)).length,
          );
        },
        whenFailed: 'Could not inspect the folder.',
      );

  @override
  Future<Result<void>> deleteNote(String noteId) => _guard(
        () async {
          final notes = await _local.readNotes();
          await _local.writeNotes(
            notes.where((n) => n.id != noteId).toList(growable: false),
          );
        },
        whenFailed: 'Could not delete the buffer.',
      );

  @override
  Future<Result<List<String>>> deleteFolder(String folderId) => _guard(
        () async {
          final folders = await _local.readFolders();
          final notes = await _local.readNotes();

          final doomed = _descendantsOf(folderId, folders);
          final orphanedNoteIds = [
            for (final note in notes)
              if (doomed.contains(note.folderId)) note.id,
          ];

          await _local.writeNotes(
            notes
                .where((n) => !doomed.contains(n.folderId))
                .toList(growable: false),
          );
          await _local.writeFolders(
            folders.where((f) => !doomed.contains(f.id)).toList(growable: false),
          );

          return List<String>.unmodifiable(orphanedNoteIds);
        },
        whenFailed: 'Could not delete the folder.',
      );

  /// [folderId] and every folder beneath it.
  ///
  /// Walks breadth-first from the root being deleted rather than recursing per
  /// folder, so a deep tree costs one pass over the rows instead of one pass
  /// per level.
  Set<String> _descendantsOf(String folderId, List<FolderModel> folders) {
    final byParent = <String?, List<FolderModel>>{};
    for (final folder in folders) {
      byParent.putIfAbsent(folder.parentId, () => []).add(folder);
    }

    final found = <String>{folderId};
    final queue = <String>[folderId];
    while (queue.isNotEmpty) {
      for (final child in byParent[queue.removeLast()] ?? const []) {
        if (found.add(child.id)) queue.add(child.id);
      }
    }
    return found;
  }
}
