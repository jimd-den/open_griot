import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/beat_stage.dart';
import '../entities/story_beat.dart';
import '../repositories/story_forge_repository.dart';

class CreateBeatInput {
  const CreateBeatInput({
    required this.chapterId,
    required this.title,
    this.stage = BeatStage.rising,
  });

  final String chapterId;
  final String title;
  final BeatStage stage;
}

final class CreateBeat implements UseCase<StoryBeat, CreateBeatInput> {
  const CreateBeat(this._repository);

  final StoryForgeRepository _repository;

  @override
  Future<Result<StoryBeat>> call(CreateBeatInput input) {
    final title = input.title.trim();
    if (title.isEmpty) {
      return Future.value(const Err(StorageFailure('A beat needs a name.')));
    }
    return _repository.createBeat(
      chapterId: input.chapterId,
      title: title,
      stage: input.stage,
    );
  }
}
