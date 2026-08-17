import 'package:dio/dio.dart';

import 'failure.dart';

/// Turns a transport error into the app's shared vocabulary, the same way
/// for every feature that talks to OpenRouter.
///
/// # Why this lives in foundation and not beside one caller
///
/// It started inside the thinktank's repository, and every later feature
/// that made its own network call either duplicated it or reached across a
/// feature boundary to reuse it. Neither is honest: this has nothing to do
/// with debates, and a fourth caller (the model catalogue) was the sign that
/// it was never really thinktank's to own. Living here means every screen's
/// error is exactly as informative as every other's — verbatim, never a
/// friendlier guess at what the gateway meant.
Failure translateDioFailure(DioException error) {
  if (error.type == DioExceptionType.cancel) {
    return const NetworkFailure('Chain killed.');
  }
  if (error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout) {
    return const TimeoutFailure('The gateway took too long to answer.');
  }
  if (error.type == DioExceptionType.connectionError) {
    return const NetworkFailure('stderr: no uplink');
  }

  final status = error.response?.statusCode;
  return switch (status) {
    401 || 403 => const CredentialFailure(
        'OpenRouter rejected that key. Check it in the key panel.',
      ),
    402 => const CredentialFailure('This OpenRouter account is out of credit.'),
    404 => const CredentialFailure(
        'No such model id. Check the spelling in the key panel.',
      ),
    429 => const NetworkFailure('Rate limited by OpenRouter. Wait and retry.'),
    // Verbatim, deliberately: the gateway's own words explain a status this
    // code does not have a specific reason to recognise better than it does.
    _ => NetworkFailure(
        'Request failed${status == null ? '' : ' ($status)'}: '
        '${error.response?.data ?? error.message ?? 'no detail'}',
      ),
  };
}
