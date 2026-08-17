import 'package:dio/dio.dart';

/// Fetches OpenRouter's published model list.
///
/// Kept apart from [OpenRouterRemoteDataSource]: that one sends a chat
/// completion and hands back a reply string, a fundamentally different shape
/// from a public GET that returns structured rows. Mixing them would make
/// the busier of the two classes responsible for a request it barely
/// resembles.
abstract interface class ModelCatalogRemoteDataSource {
  /// Returns each row's raw JSON — untranslated, so the repository above
  /// decides what "free" and "recent" mean rather than this transport-only
  /// class guessing.
  Future<List<Map<String, dynamic>>> listModels();
}

class DioModelCatalogDataSource implements ModelCatalogRemoteDataSource {
  DioModelCatalogDataSource(this._dio);

  final Dio _dio;

  static const String endpoint = 'https://openrouter.ai/api/v1/models';

  @override
  Future<List<Map<String, dynamic>>> listModels() async {
    final response = await _dio.get<Map<String, dynamic>>(endpoint);

    final data = response.data?['data'];
    if (data is! List) {
      throw const FormatException('OpenRouter returned no model list.');
    }

    return data.whereType<Map<String, dynamic>>().toList(growable: false);
  }
}
