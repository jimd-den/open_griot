import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/story_forge_models.dart';

abstract interface class StoryForgeLocalDataSource {
  Future<List<ChapterModel>> readChapters();
  Future<void> writeChapters(List<ChapterModel> chapters);

  Future<List<StoryBeatModel>> readBeats();
  Future<void> writeBeats(List<StoryBeatModel> beats);

  Future<List<VisualArtifactModel>> readArtifacts();
  Future<void> writeArtifacts(List<VisualArtifactModel> artifacts);

  Future<List<ProvocationModel>> readProvocations();
  Future<void> writeProvocations(List<ProvocationModel> provocations);
}

class SharedPrefsStoryForgeDataSource implements StoryForgeLocalDataSource {
  const SharedPrefsStoryForgeDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String _chaptersKey = 'griot.story_forge.chapters';
  static const String _beatsKey = 'griot.story_forge.beats';
  static const String _artifactsKey = 'griot.story_forge.artifacts';
  static const String _provocationsKey = 'griot.story_forge.provocations';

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
  Future<List<ChapterModel>> readChapters() async =>
      _readRows(_chaptersKey).map(ChapterModel.fromJson).toList(growable: false);

  @override
  Future<void> writeChapters(List<ChapterModel> chapters) => _writeRows(
        _chaptersKey,
        chapters.map((c) => c.toJson()).toList(growable: false),
      );

  @override
  Future<List<StoryBeatModel>> readBeats() async =>
      _readRows(_beatsKey).map(StoryBeatModel.fromJson).toList(growable: false);

  @override
  Future<void> writeBeats(List<StoryBeatModel> beats) => _writeRows(
        _beatsKey,
        beats.map((b) => b.toJson()).toList(growable: false),
      );

  @override
  Future<List<VisualArtifactModel>> readArtifacts() async => _readRows(
        _artifactsKey,
      ).map(VisualArtifactModel.fromJson).toList(growable: false);

  @override
  Future<void> writeArtifacts(List<VisualArtifactModel> artifacts) =>
      _writeRows(
        _artifactsKey,
        artifacts.map((a) => a.toJson()).toList(growable: false),
      );

  @override
  Future<List<ProvocationModel>> readProvocations() async => _readRows(
        _provocationsKey,
      ).map(ProvocationModel.fromJson).toList(growable: false);

  @override
  Future<void> writeProvocations(List<ProvocationModel> provocations) =>
      _writeRows(
        _provocationsKey,
        provocations.map((p) => p.toJson()).toList(growable: false),
      );
}
