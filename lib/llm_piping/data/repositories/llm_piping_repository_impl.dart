import 'package:dio/dio.dart';

import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/extracted_atom.dart';
import '../../domain/repositories/llm_piping_repository.dart';
import '../datasources/openrouter_remote_data_source.dart';
import '../models/atom_transcript.dart';

/// Where a network call becomes either a list of atoms or a sentence
/// explaining why there isn't one.
class LlmPipingRepositoryImpl implements LlmPipingRepository {
  const LlmPipingRepositoryImpl(this._remote);

  final OpenRouterRemoteDataSource _remote;

  @override
  Future<Result<List<ExtractedAtom>>> extractAtoms({
    required String sourceText,
    required PipeCredentials credentials,
  }) async {
    try {
      final reply = await _remote.complete(
        apiKey: credentials.apiKey,
        modelId: credentials.modelId,
        systemPrompt: AtomTranscript.systemPrompt,
        userPrompt: AtomTranscript.userPromptFor(sourceText),
      );

      final atoms = AtomTranscript.parse(reply);

      // The call succeeded and the model said *something*, but nothing
      // survived parsing. That is a distinct situation from a network
      // failure, and the honest thing is to say so rather than show an
      // empty list that looks like a correct answer.
      if (atoms.isEmpty) {
        return const Err(
          ParseFailure('The model replied, but produced no usable atoms.'),
        );
      }

      return Ok(atoms);
    } on DioException catch (error) {
      return Err(_translate(error));
    } on FormatException catch (error) {
      return Err(ParseFailure(error.message));
    } catch (error) {
      // A last line of defence. A gateway that answers with HTML instead of
      // JSON, or a proxy that mangles the body, would otherwise crash the app
      // rather than print one red line and let the user try again.
      return Err(NetworkFailure('Pipeline failed unexpectedly ($error).'));
    }
  }

  /// Turns a transport error into something worth reading.
  ///
  /// # Why the status code is interpreted here
  ///
  /// `401` means nothing to the person holding the phone, but "your key was
  /// rejected" tells them exactly which of the app's two settings to go fix.
  /// Interpretation belongs at the boundary, where the raw signal still
  /// exists — the screen only ever sees the sentence.
  Failure _translate(DioException error) {
    final status = error.response?.statusCode;

    return switch (status) {
      401 || 403 => const CredentialFailure(
          'OpenRouter rejected that key. Check it in the key panel.',
        ),
      402 => const CredentialFailure(
          'This OpenRouter account is out of credit.',
        ),
      404 => const CredentialFailure(
          'No such model id. Check the spelling in the key panel.',
        ),
      429 => const NetworkFailure(
          'Rate limited by OpenRouter. Wait a moment and run again.',
        ),
      _ when error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout =>
        const NetworkFailure('The model took too long to answer.'),
      _ when error.type == DioExceptionType.connectionError =>
        const NetworkFailure('No route to OpenRouter. Is the device online?'),
      _ => NetworkFailure(
          'Pipeline failed${status == null ? '' : ' ($status)'}.',
        ),
    };
  }
}
