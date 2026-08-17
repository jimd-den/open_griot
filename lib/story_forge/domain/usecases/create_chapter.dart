import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/chapter.dart';
import '../repositories/story_forge_repository.dart';

class CreateChapterInput {
  const CreateChapterInput({required this.storyId, required this.title});

  final String storyId;
  final String title;
}

final class CreateChapter implements UseCase<Chapter, CreateChapterInput> {
  const CreateChapter(this._repository);

  final StoryForgeRepository _repository;

  @override
  Future<Result<Chapter>> call(CreateChapterInput input) {
    final title = input.title.trim();
    if (title.isEmpty) {
      return Future.value(const Err(StorageFailure('A chapter needs a name.')));
    }
    return _repository.createChapter(storyId: input.storyId, title: title);
  }
}
