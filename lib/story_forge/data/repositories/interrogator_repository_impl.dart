import 'dart:math';

import 'package:dio/dio.dart';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../llm_piping/data/datasources/openrouter_remote_data_source.dart';
import '../../domain/entities/provocation.dart';
import '../../domain/policy/story_policy.dart';
import '../../domain/repositories/interrogator_repository.dart';
import '../models/provocation_transcript.dart';

/// Puts questions to the model and brings back only questions.
///
/// Reuses [OpenRouterRemoteDataSource] rather than opening a second HTTP path:
/// the key, the model id and the error translation are the same ones the
/// extraction pipeline already uses, and duplicating them would mean two
/// places to fix when OpenRouter changes an error code.
class InterrogatorRepositoryImpl implements InterrogatorRepository {
  InterrogatorRepositoryImpl(this._remote, {StoryPolicy? policy})
      : _policy = policy ?? StoryPolicy();

  final OpenRouterRemoteDataSource _remote;
  final StoryPolicy _policy;
  final Random _random = Random();

  String _newId() {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return 'prv-$stamp-$salt';
  }

  @override
  Future<Result<List<Provocation>>> interrogate(
    InterrogationBrief brief,
  ) async {
    try {
      final reply = await _remote.complete(
        apiKey: brief.credentials.apiKey,
        modelId: brief.credentials.modelId,
        systemPrompt: ProvocationTranscript.systemPrompt(_policy),
        userPrompt: ProvocationTranscript.userPromptFor(
          beatTitle: brief.beatTitle,
          stage: brief.stage,
          artifactNames: brief.artifactNames,
          manuscript: brief.manuscript,
        ),
      );

      final drafts = ProvocationTranscript.parse(reply);
      if (drafts.isEmpty) {
        return const Err(
          ParseFailure('The interrogator replied, but asked nothing.'),
        );
      }

      final askedAt = DateTime.now();

      // Everything the model returned is handed on, prose included. Judging is
      // the use case's job — a repository that quietly dropped the refused
      // lines would also hide the fact that they were sent.
      return Ok(
        List<Provocation>.unmodifiable([
          for (final draft in drafts)
            Provocation(
              id: _newId(),
              beatId: brief.beatId,
              action: draft.action,
              text: draft.text,
              askedAt: askedAt,
            ),
        ]),
      );
    } on DioException catch (error) {
      return Err(_translate(error));
    } on FormatException catch (error) {
      return Err(ParseFailure(error.message));
    } catch (error) {
      return Err(NetworkFailure('Interrogation failed unexpectedly ($error).'));
    }
  }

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
          'Rate limited by OpenRouter. Wait a moment and ask again.',
        ),
      _ when error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout =>
        const NetworkFailure('The interrogator took too long to answer.'),
      _ when error.type == DioExceptionType.connectionError =>
        const NetworkFailure('No route to OpenRouter. Is the device online?'),
      _ => NetworkFailure(
          'Interrogation failed${status == null ? '' : ' ($status)'}.',
        ),
    };
  }
}
