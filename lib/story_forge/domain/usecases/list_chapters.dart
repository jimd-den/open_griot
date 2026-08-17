import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/chapter.dart';
import '../repositories/story_forge_repository.dart';

final class ListChapters implements UseCase<List<Chapter>, String> {
  const ListChapters(this._repository);

  final StoryForgeRepository _repository;

  @override
  Future<Result<List<Chapter>>> call(String storyId) =>
      _repository.loadChapters(storyId);
}
