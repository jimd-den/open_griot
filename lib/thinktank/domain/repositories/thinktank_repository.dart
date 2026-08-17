import '../../../foundation/result.dart';
import '../entities/agent.dart';
import '../entities/debate_chain.dart';

/// Local storage for the roster and everything it has said.
abstract interface class ThinktankRepository {
  Future<Result<List<Agent>>> loadAgents();

  /// Adds or replaces one agent. Rejects a name already taken by a different
  /// agent — two identical headers in a transcript would make the reply
  /// references meaningless.
  Future<Result<Agent>> saveAgent({
    String? id,
    required String name,
    required String model,
    required String prompt,
    required AgentRole role,
  });

  Future<Result<void>> removeAgent(String id);

  /// Replaces the whole roster at once, for a generated panel.
  Future<Result<List<Agent>>> replaceRoster(List<Agent> agents);

  /// Newest first — the order the history list reads in.
  Future<Result<List<DebateChain>>> loadChains();

  Future<Result<DebateChain>> saveChain(DebateChain chain);
}
