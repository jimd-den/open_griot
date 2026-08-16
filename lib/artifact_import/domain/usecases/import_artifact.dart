import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/artifact.dart';
import '../repositories/artifact_repository.dart';

/// Load raw source text from a file on the device.
final class ImportArtifact implements UseCase<Artifact?, NoInput> {
  const ImportArtifact(this._repository);

  final ArtifactRepository _repository;

  @override
  Future<Result<Artifact?>> call(NoInput input) =>
      _repository.pickTextArtifact();
}
