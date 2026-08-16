import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/folder_model.dart';
import '../models/note_model.dart';

/// # Why this file is allowed to be boring
///
/// This is the only place in the app that touches the device's storage. It
/// reads two lists, writes two lists, and holds no opinions about what any of
/// it means.
///
/// Concentrating all the mechanical work here is what leaves every other file
/// free to be about ideas. If the notebook ever moves to a real database, one
/// file is rewritten and nothing else notices.
///
/// It throws on failure rather than returning a [Result]; translating those
/// throws into the app's shared vocabulary is the repository's job, one layer
/// up. Each layer speaks its own natural language, and the seams do the
/// interpreting.
abstract interface class NoteKeepingLocalDataSource {
  Future<List<FolderModel>> readFolders();
  Future<void> writeFolders(List<FolderModel> folders);
  Future<List<NoteModel>> readNotes();
  Future<void> writeNotes(List<NoteModel> notes);
}

class SharedPrefsNoteKeepingDataSource implements NoteKeepingLocalDataSource {
  const SharedPrefsNoteKeepingDataSource(this._prefs);

  final SharedPreferences _prefs;

  // Namespaced keys. The device's storage is shared with every other part of
  // the app, so a prefix keeps these two lists from colliding with anything
  // added later.
  static const String _foldersKey = 'griot.note_keeping.folders';
  static const String _notesKey = 'griot.note_keeping.notes';

  /// Reads one key and hands back its rows, treating "never written" and
  /// "written but empty" as the same thing — an empty notebook.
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
