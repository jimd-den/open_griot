import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/visual_artifact.dart';
import '../repositories/story_forge_repository.dart';

final class ListArtifacts implements UseCase<List<VisualArtifact>, String> {
  const ListArtifacts(this._repository);

  final StoryForgeRepository _repository;

  @override
  Future<Result<List<VisualArtifact>>> call(String beatId) =>
      _repository.loadArtifacts(beatId);
}
