import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/folder_model.dart';
import '../models/note_model.dart';

abstract interface class NoteKeepingLocalDataSource {
  /// Brings storage written by an older build up to the current shape.
  ///
  /// Safe to call repeatedly — it is a no-op once storage is current.
  Future<void> migrate();

  Future<List<FolderModel>> readFolders();
  Future<void> writeFolders(List<FolderModel> folders);
  Future<List<NoteModel>> readNotes();
  Future<void> writeNotes(List<NoteModel> notes);
}

class SharedPrefsNoteKeepingDataSource implements NoteKeepingLocalDataSource {
  const SharedPrefsNoteKeepingDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String _foldersKey = 'griot.note_keeping.folders';
  static const String _notesKey = 'griot.note_keeping.notes';
  static const String _schemaKey = 'griot.note_keeping.schema';

  /// 1 — flat folders, every buffer inside one.
  /// 2 — folders nest, and both folders and buffers may sit at home.
  static const int currentSchema = 2;

  /// # Why this exists when the decoders already tolerate missing fields
  ///
  /// [FolderModel.fromJson] reads an absent `parentId` as null, so a v1 row
  /// would in fact load correctly without any of this. What it would not do is
  /// *say* which shape it is in — and the next schema change would then have
  /// to guess, by sniffing for fields, what this build could simply have
  /// written down.
  ///
  /// So the rows are rewritten once in the current shape and stamped. The
  /// migration is cheap because it is the only one; keeping it cheap is the
  /// reason to record the version now rather than after it stops being.
  @override
  Future<void> migrate() async {
    final found = _prefs.getInt(_schemaKey) ?? 1;
    if (found >= currentSchema) return;

    // v1 → v2: rows gain an explicit parentId, and every existing folder and
    // buffer keeps exactly the place it already had. Nothing moves.
    final folders = _readRows(_foldersKey).map(FolderModel.fromJson).toList();
    final notes = _readRows(_notesKey).map(NoteModel.fromJson).toList();

    await writeFolders(folders);
    await writeNotes(notes);
    await _prefs.setInt(_schemaKey, currentSchema);
  }

  List<Map<String, dynamic>> _readRows(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  @override
  Future<List<FolderModel>> readFolders() async =>
      _readRows(_foldersKey).map(FolderModel.fromJson).toList(growable: false);

  @override
  Future<void> writeFolders(List<FolderModel> folders) async {
    await _prefs.setString(
      _foldersKey,
      jsonEncode(folders.map((f) => f.toJson()).toList(growable: false)),
    );
  }

  @override
  Future<List<NoteModel>> readNotes() async =>
      _readRows(_notesKey).map(NoteModel.fromJson).toList(growable: false);

  @override
  Future<void> writeNotes(List<NoteModel> notes) async {
    await _prefs.setString(
      _notesKey,
      jsonEncode(notes.map((n) => n.toJson()).toList(growable: false)),
    );
  }
}
