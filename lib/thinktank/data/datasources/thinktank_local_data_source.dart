import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/thinktank_models.dart';

abstract interface class ThinktankLocalDataSource {
  Future<List<AgentModel>> readAgents();
  Future<void> writeAgents(List<AgentModel> agents);

  Future<List<DebateChainModel>> readChains();
  Future<void> writeChains(List<DebateChainModel> chains);
}

class SharedPrefsThinktankDataSource implements ThinktankLocalDataSource {
  const SharedPrefsThinktankDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String _agentsKey = 'griot.thinktank.agents';
  static const String _chainsKey = 'griot.thinktank.chains';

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
  Future<List<AgentModel>> readAgents() async =>
      _readRows(_agentsKey).map(AgentModel.fromJson).toList(growable: false);

  @override
  Future<void> writeAgents(List<AgentModel> agents) => _writeRows(
        _agentsKey,
        agents.map((agent) => agent.toJson()).toList(growable: false),
      );

  @override
  Future<List<DebateChainModel>> readChains() async => _readRows(_chainsKey)
      .map(DebateChainModel.fromJson)
      .toList(growable: false);

  @override
  Future<void> writeChains(List<DebateChainModel> chains) => _writeRows(
        _chainsKey,
        chains.map((chain) => chain.toJson()).toList(growable: false),
      );
}
