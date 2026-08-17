import 'package:dio/dio.dart';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../llm_piping/data/datasources/openrouter_remote_data_source.dart';
import '../../domain/policy/debate_policy.dart';
import '../../domain/repositories/debate_repository.dart';
import '../models/debate_transcript.dart';
import '../models/roster_transcript.dart';

class DebateRepositoryImpl implements DebateRepository {
  DebateRepositoryImpl(this._remote, {DebatePolicy? policy})
      : _policy = policy ?? DebatePolicy();

  final OpenRouterRemoteDataSource _remote;

  /// Pasted into every agent's system prompt. The prompt is the courtesy; the
  /// evaluator that runs after the reply is the guarantee.
  final DebatePolicy _policy;

  @override
  Future<Result<List<AgentDraft>>> draftRoster(RosterBrief brief) async {
    try {
      final reply = await _remote.complete(
        apiKey: brief.credentials.apiKey,
        modelId: brief.credentials.modelId,
        systemPrompt: RosterTranscript.systemPrompt(brief.credentials.modelId),
        userPrompt: RosterTranscript.userPrompt(brief.description),
      );

      final drafts = RosterTranscript.parse(reply);
      if (drafts.isEmpty) {
        return const Err(
          ParseFailure('The mainframe answered, but named no agents.'),
        );
      }
      return Ok(List.unmodifiable(drafts));
    } on DioException catch (error) {
      return Err(translateDioFailure(error));
    } on FormatException catch (error) {
      return Err(ParseFailure(error.message));
    } catch (error) {
      return Err(NetworkFailure('Roster generation failed ($error).'));
    }
  }

  @override
  Future<Result<TurnReply>> runTurn(TurnBrief brief) async {
    final clock = Stopwatch()..start();

    try {
      final reply = await _remote.complete(
        apiKey: brief.credentials.apiKey,
        // The agent's own model, not the workspace default — a roster whose
        // members all think alike is not a panel.
        modelId: brief.agent.model,
        systemPrompt: DebateTranscript.systemPrompt(brief.agent, _policy),
        userPrompt: DebateTranscript.userPrompt(
          query: brief.query,
          pins: brief.pins,
          priorTurns: brief.priorTurns,
          manuscript: brief.manuscript,
        ),
        abort: brief.abort,
      );

      clock.stop();

      final segments = DebateTranscript.parse(reply);
      if (segments.isEmpty) {
        return const Err(ParseFailure('The agent replied with nothing.'));
      }

      return Ok(
        TurnReply(
          segments: List.unmodifiable(segments),
          latencyMs: clock.elapsedMilliseconds,
        ),
      );
    } on DioException catch (error) {
      return Err(translateDioFailure(error));
    } on FormatException catch (error) {
      return Err(ParseFailure(error.message));
    } catch (error) {
      return Err(NetworkFailure('The turn failed unexpectedly ($error).'));
    }
  }
}

/// Shared by both calls, and deliberately verbatim about server errors: the
/// SRD forbids inventing a friendlier message than the gateway actually gave.
Failure translateDioFailure(DioException error) {
  if (error.type == DioExceptionType.cancel) {
    return const NetworkFailure('Chain killed.');
  }
  if (error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout) {
    return const TimeoutFailure('The agent took too long to answer.');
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
        'No such model id. Check the agent\'s model field.',
      ),
    429 => const NetworkFailure('Rate limited by OpenRouter. Wait and retry.'),
    _ => NetworkFailure(
        'Turn failed${status == null ? '' : ' ($status)'}: '
        '${error.response?.data ?? error.message ?? 'no detail'}',
      ),
  };
}
