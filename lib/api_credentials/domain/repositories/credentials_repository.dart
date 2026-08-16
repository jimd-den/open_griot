import '../../../foundation/result.dart';
import '../entities/pipe_credentials.dart';

/// The promise that credentials can be remembered between launches.
///
/// Deliberately tiny. A larger surface here would invite the rest of the app
/// to start asking storage questions about a secret, when all it ever needs
/// is to read one and write one.
abstract interface class CredentialsRepository {
  /// Returns [PipeCredentials.empty] rather than nothing when the user has
  /// not configured anything yet, so callers never have to handle absence as
  /// a special case.
  Future<Result<PipeCredentials>> load();

  Future<Result<PipeCredentials>> save(PipeCredentials credentials);
}
