import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/story_beat.dart';
import '../repositories/story_forge_repository.dart';

final class ListBeats implements UseCase<List<StoryBeat>, String> {
  const ListBeats(this._repository);

  final StoryForgeRepository _repository;

  @override
  Future<Result<List<StoryBeat>>> call(String chapterId) =>
      _repository.loadBeats(chapterId);
}
