import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/provocation.dart';
import '../repositories/story_forge_repository.dart';

final class ListProvocations implements UseCase<List<Provocation>, String> {
  const ListProvocations(this._repository);

  final StoryForgeRepository _repository;

  @override
  Future<Result<List<Provocation>>> call(String beatId) =>
      _repository.loadProvocations(beatId);
}
