import 'package:dio/dio.dart';

import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/dio_failure_translator.dart';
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
        systemPrompt: AtomTranscript.systemPrompt(persona: credentials.systemPrompt),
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
      return Err(translateDioFailure(error));
    } on FormatException catch (error) {
      return Err(ParseFailure(error.message));
    } catch (error) {
      // A last line of defence. A gateway that answers with HTML instead of
      // JSON, or a proxy that mangles the body, would otherwise crash the app
      // rather than print one red line and let the user try again.
      return Err(NetworkFailure('Pipeline failed unexpectedly ($error).'));
    }
  }
}
