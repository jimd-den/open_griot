import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/artifact.dart';
import '../../domain/repositories/artifact_repository.dart';
import '../datasources/file_picker_artifact_data_source.dart';

class ArtifactRepositoryImpl implements ArtifactRepository {
  const ArtifactRepositoryImpl(this._picker);

  final ArtifactPickerDataSource _picker;

  /// Roughly a novel's worth of characters.
  ///
  /// # Why there is a ceiling at all
  ///
  /// Anything larger is almost certainly not a note — it is a log, a dump, or
  /// a binary that happens to have a text-like name. Letting it in would
  /// freeze the editor and, worse, get sent to a model that charges by the
  /// token.
  static const int _maxCharacters = 400000;

  @override
  Future<Result<Artifact?>> pickTextArtifact() async {
    try {
      final picked = await _picker.pick();

      // The user closed the browser. Nothing happened, and nothing is wrong.
      if (picked == null) return const Ok(null);

      final text = decodeArtifactText(picked.bytes);

      if (text.trim().isEmpty) {
        return Err(StorageFailure('${picked.name} holds no readable text.'));
      }

      if (text.length > _maxCharacters) {
        return Err(
          StorageFailure(
            '${picked.name} is too large to pipe (${text.length} chars).',
          ),
        );
      }

      return Ok(Artifact(name: picked.name, text: text));
    } catch (error) {
      return Err(StorageFailure('Could not read that file ($error).'));
    }
  }
}
