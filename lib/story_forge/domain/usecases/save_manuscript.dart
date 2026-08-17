import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/story_beat.dart';
import '../repositories/story_forge_repository.dart';

class SaveManuscriptInput {
  const SaveManuscriptInput({required this.beatId, required this.manuscript});

  final String beatId;
  final String manuscript;
}

/// Writes the author's prose back to a beat.
///
/// Unlike every other write in this feature there is no validation here — not
/// even an empty check. Deleting everything you wrote is a legitimate editing
/// decision, and a use case that second-guessed it would be the first thing in
/// GRIOT to overrule the author about their own manuscript.
final class SaveManuscript implements UseCase<StoryBeat, SaveManuscriptInput> {
  const SaveManuscript(this._repository);

  final StoryForgeRepository _repository;

  @override
  Future<Result<StoryBeat>> call(SaveManuscriptInput input) =>
      _repository.saveManuscript(
        beatId: input.beatId,
        manuscript: input.manuscript,
      );
}
