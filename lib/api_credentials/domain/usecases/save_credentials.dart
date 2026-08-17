import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/pipe_credentials.dart';
import '../repositories/credentials_repository.dart';

/// Remember the key and model for next time.
final class SaveCredentials
    implements UseCase<PipeCredentials, PipeCredentials> {
  const SaveCredentials(this._repository);

  final CredentialsRepository _repository;

  @override
  Future<Result<PipeCredentials>> call(PipeCredentials input) {
    // Keys pasted from a browser routinely arrive wrapped in whitespace, and
    // a stray newline in an HTTP header is rejected outright by the server —
    // producing a baffling failure for what looks like a correct key.
    final cleaned = PipeCredentials(
      apiKey: input.apiKey.trim(),
      modelId: input.modelId.trim(),
      systemPrompt: input.systemPrompt.trim(),
    );

    return _repository.save(cleaned);
  }
}
