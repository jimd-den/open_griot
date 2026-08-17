import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/agent.dart';
import '../repositories/thinktank_repository.dart';

final class ListAgents implements UseCase<List<Agent>, NoInput> {
  const ListAgents(this._repository);

  final ThinktankRepository _repository;

  @override
  Future<Result<List<Agent>>> call(NoInput input) => _repository.loadAgents();
}

class SaveAgentInput {
  const SaveAgentInput({
    this.id,
    required this.name,
    required this.model,
    required this.prompt,
    this.role = AgentRole.panelist,
  });

  /// Null creates; set updates in place.
  final String? id;

  final String name;
  final String model;
  final String prompt;
  final AgentRole role;
}

final class SaveAgent implements UseCase<Agent, SaveAgentInput> {
  const SaveAgent(this._repository);

  final ThinktankRepository _repository;

  @override
  Future<Result<Agent>> call(SaveAgentInput input) => _repository.saveAgent(
        id: input.id,
        name: input.name,
        model: input.model,
        prompt: input.prompt,
        role: input.role,
      );
}

final class RemoveAgent implements UseCase<void, String> {
  const RemoveAgent(this._repository);

  final ThinktankRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.removeAgent(id);
}
