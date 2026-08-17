import 'package:dio/dio.dart';

import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../llm_piping/data/datasources/openrouter_remote_data_source.dart';
import '../../../thinktank/data/repositories/debate_repository_impl.dart'
    show translateDioFailure;
import '../../domain/entities/wiki_entity.dart';
import '../../domain/repositories/entity_oracle.dart';
import '../models/entity_transcript.dart';

class EntityOracleImpl implements EntityOracle {
  EntityOracleImpl(this._remote);

  final OpenRouterRemoteDataSource _remote;

  @override
  Future<Result<WikiEntity>> generate({
    required String label,
    required String context,
    required PipeCredentials credentials,
  }) async {
    try {
      final reply = await _remote.complete(
        apiKey: credentials.apiKey,
        modelId: credentials.modelId,
        systemPrompt: EntityTranscript.systemPrompt(),
        userPrompt: EntityTranscript.userPrompt(label: label, context: context),
      );
      return Ok(EntityTranscript.parse(reply, label: label));
    } on DioException catch (error) {
      return Err(translateDioFailure(error));
    } on FormatException catch (error) {
      return Err(ParseFailure(error.message));
    } catch (error) {
      return Err(NetworkFailure('Entity generation failed ($error).'));
    }
  }
}
