import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/pipe_credentials.dart';
import '../../domain/repositories/credentials_repository.dart';
import '../datasources/credentials_local_data_source.dart';

class CredentialsRepositoryImpl implements CredentialsRepository {
  const CredentialsRepositoryImpl(this._local);

  final CredentialsLocalDataSource _local;

  @override
  Future<Result<PipeCredentials>> load() async {
    try {
      final key = await _local.readApiKey();
      final model = await _local.readModelId();
      final systemPrompt = await _local.readSystemPrompt();

      return Ok(
        PipeCredentials(
          apiKey: key ?? '',
          // A first-time user should be able to paste a key and immediately
          // run something. Falling back to a sensible default model removes
          // one decision from the very first minute of using the app.
          modelId: (model == null || model.isEmpty)
              ? PipeCredentials.empty.modelId
              : model,
          systemPrompt: systemPrompt ?? '',
        ),
      );
    } catch (error) {
      return Err(StorageFailure('Could not read your saved key ($error).'));
    }
  }

  @override
  Future<Result<PipeCredentials>> save(PipeCredentials credentials) async {
    try {
      await _local.write(
        apiKey: credentials.apiKey,
        modelId: credentials.modelId,
        systemPrompt: credentials.systemPrompt,
      );
      return Ok(credentials);
    } catch (error) {
      return Err(StorageFailure('Could not save your key ($error).'));
    }
  }
}
