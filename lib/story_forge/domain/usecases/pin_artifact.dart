import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/visual_artifact.dart';
import '../repositories/photo_picker_repository.dart';
import '../repositories/story_forge_repository.dart';

/// Pins a reference image to a beat, from picker to shelf.
///
/// Returns `null` when the writer dismissed the picker — a cancellation is not
/// a failure, and turning it into one would put an error message on screen
/// every time somebody changed their mind.
final class PinArtifact implements UseCase<VisualArtifact?, String> {
  const PinArtifact(this._picker, this._forge);

  final PhotoPickerRepository _picker;

  /// Where the pinned reference is recorded.
  final StoryForgeRepository _forge;

  @override
  Future<Result<VisualArtifact?>> call(String beatId) async {
    final picked = await _picker.pickPhoto();

    return switch (picked) {
      Err(:final failure) => Err(failure),
      Ok(value: null) => const Ok(null),
      Ok(:final value) => await _forge
          .pinArtifact(
            beatId: beatId,
            filename: value!.filename,
            path: value.location,
          )
          .then((result) => result.map<VisualArtifact?>((a) => a)),
    };
  }
}
