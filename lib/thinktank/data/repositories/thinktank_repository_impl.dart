import 'dart:math';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/agent.dart';
import '../../domain/entities/debate_chain.dart';
import '../../domain/repositories/thinktank_repository.dart';
import '../datasources/thinktank_local_data_source.dart';
import '../models/thinktank_models.dart';

class ThinktankRepositoryImpl implements ThinktankRepository {
  ThinktankRepositoryImpl(this._local);

  final ThinktankLocalDataSource _local;
  final Random _random = Random();

  /// The most chains kept on device. History is meant to be a wiki, not a
  /// disk-filling log; the oldest chain falls off rather than the newest
  /// failing to save.
  static const int chainCeiling = 200;

  Future<Result<T>> _guard<T>(Future<T> Function() body) async {
    try {
      return Ok(await body());
    } catch (error) {
      return Err(StorageFailure('Thinktank storage failed ($error).'));
    }
  }

  @override
  Future<Result<List<Agent>>> loadAgents() => _guard(() async {
        final rows = await _local.readAgents();
        final agents = rows.map((row) => row.toEntity()).toList()
          ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
        return List<Agent>.unmodifiable(agents);
      });

  @override
  Future<Result<Agent>> saveAgent({
    String? id,
    required String name,
    required String model,
    required String prompt,
    required AgentRole role,
  }) async {
    final normalised = Agent.normaliseName(name);
    if (model.trim().isEmpty) {
      return const Err(ParseFailure('An agent needs a model id.'));
    }
    if (prompt.trim().isEmpty) {
      return const Err(ParseFailure('An agent needs a system prompt.'));
    }

    final existing = await loadAgents();
    if (existing case Err(:final failure)) return Err(failure);
    final roster = (existing as Ok<List<Agent>>).value;

    // Two identical headers would make `↳ Replying to ENGINEER` ambiguous, so
    // the clash is refused here rather than papered over with a suffix.
    if (roster.any((agent) => agent.name == normalised && agent.id != id)) {
      return Err(ParseFailure('$normalised is already on the roster.'));
    }

    return _guard(() async {
      final rows = [...await _local.readAgents()];
      final at = id == null ? -1 : rows.indexWhere((row) => row.id == id);

      // Only one synthesizer: promoting a second would demote the first
      // silently, so the newcomer wins and the old one becomes a panelist.
      if (role == AgentRole.synthesizer) {
        for (var i = 0; i < rows.length; i++) {
          if (rows[i].id != id && rows[i].role == AgentRole.synthesizer.name) {
            rows[i] = AgentModel.fromEntity(
              rows[i].toEntity().copyWith(role: AgentRole.panelist),
            );
          }
        }
      }

      final agent = Agent(
        id: id ?? _newId(),
        name: normalised,
        model: model.trim(),
        prompt: prompt.trim(),
        role: role,
        ordinal: at == -1 ? rows.length : rows[at].ordinal,
      );

      if (at == -1) {
        rows.add(AgentModel.fromEntity(agent));
      } else {
        rows[at] = AgentModel.fromEntity(agent);
      }

      await _local.writeAgents(rows);
      return agent;
    });
  }

  @override
  Future<Result<void>> removeAgent(String id) => _guard(() async {
        final rows = [...await _local.readAgents()]
          ..removeWhere((row) => row.id == id);
        // Ordinals are re-packed so turn order stays 0,1,2 with no gap for the
        // agent that left.
        final packed = [
          for (var i = 0; i < rows.length; i++)
            AgentModel.fromEntity(rows[i].toEntity().copyWith(ordinal: i)),
        ];
        await _local.writeAgents(packed);
      });

  @override
  Future<Result<List<Agent>>> replaceRoster(List<Agent> agents) =>
      _guard(() async {
        final packed = [
          for (var i = 0; i < agents.length; i++)
            AgentModel.fromEntity(agents[i].copyWith(ordinal: i)),
        ];
        await _local.writeAgents(packed);
        return List<Agent>.unmodifiable(
          packed.map((row) => row.toEntity()),
        );
      });

  @override
  Future<Result<List<DebateChain>>> loadChains() => _guard(() async {
        final rows = await _local.readChains();
        final chains = rows.map((row) => row.toEntity()).toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return List<DebateChain>.unmodifiable(chains);
      });

  @override
  Future<Result<DebateChain>> saveChain(DebateChain chain) => _guard(() async {
        final rows = [...await _local.readChains()];
        final at = rows.indexWhere((row) => row.id == chain.id);
        final row = DebateChainModel.fromEntity(chain);

        if (at == -1) {
          rows.add(row);
        } else {
          rows[at] = row;
        }

        rows.sort((a, b) => a.startedAtMillis.compareTo(b.startedAtMillis));
        final kept = rows.length <= chainCeiling
            ? rows
            : rows.sublist(rows.length - chainCeiling);

        await _local.writeChains(kept);
        return chain;
      });

  String _newId() {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return 'agt-$stamp-$salt';
  }
}
