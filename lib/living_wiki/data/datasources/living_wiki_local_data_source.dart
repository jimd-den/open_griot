import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/living_wiki_models.dart';

abstract interface class LivingWikiLocalDataSource {
  Future<List<WikiEntryModel>> readEntries();
  Future<void> writeEntries(List<WikiEntryModel> entries);

  Future<List<WikiEntityModel>> readEntities();
  Future<void> writeEntities(List<WikiEntityModel> entities);
}

class SharedPrefsLivingWikiDataSource implements LivingWikiLocalDataSource {
  const SharedPrefsLivingWikiDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String _entriesKey = 'griot.livingwiki.entries';
  static const String _entitiesKey = 'griot.livingwiki.entities';

  List<Map<String, dynamic>> _readRows(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<void> _writeRows(String key, List<Map<String, dynamic>> rows) =>
      _prefs.setString(key, jsonEncode(rows));

  @override
  Future<List<WikiEntryModel>> readEntries() async =>
      _readRows(_entriesKey).map(WikiEntryModel.fromJson).toList(growable: false);

  @override
  Future<void> writeEntries(List<WikiEntryModel> entries) => _writeRows(
        _entriesKey,
        entries.map((entry) => entry.toJson()).toList(growable: false),
      );

  @override
  Future<List<WikiEntityModel>> readEntities() async => _readRows(_entitiesKey)
      .map(WikiEntityModel.fromJson)
      .toList(growable: false);

  @override
  Future<void> writeEntities(List<WikiEntityModel> entities) => _writeRows(
        _entitiesKey,
        entities.map((entity) => entity.toJson()).toList(growable: false),
      );
}
