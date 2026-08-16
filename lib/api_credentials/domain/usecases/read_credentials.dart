import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/pipe_credentials.dart';
import '../repositories/credentials_repository.dart';

/// Recall the key and model chosen on a previous launch.
final class ReadCredentials implements UseCase<PipeCredentials, NoInput> {
  const ReadCredentials(this._repository);

  final CredentialsRepository _repository;

  @override
  Future<Result<PipeCredentials>> call(NoInput input) => _repository.load();
}
