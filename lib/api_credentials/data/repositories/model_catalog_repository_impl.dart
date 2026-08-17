import 'package:dio/dio.dart';

import '../../../foundation/dio_failure_translator.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/open_router_model.dart';
import '../../domain/repositories/model_catalog_repository.dart';
import '../datasources/model_catalog_remote_data_source.dart';

class ModelCatalogRepositoryImpl implements ModelCatalogRepository {
  const ModelCatalogRepositoryImpl(this._remote);

  final ModelCatalogRemoteDataSource _remote;

  @override
  Future<Result<List<OpenRouterModel>>> listModels() async {
    try {
      final rows = await _remote.listModels();
      final models = rows.map(_modelFrom).whereType<OpenRouterModel>().toList();

      if (models.isEmpty) {
        return const Err(ParseFailure('OpenRouter listed no models.'));
      }
      return Ok(List.unmodifiable(models));
    } on DioException catch (error) {
      return Err(translateDioFailure(error));
    } on FormatException catch (error) {
      return Err(ParseFailure(error.message));
    } catch (error) {
      return Err(NetworkFailure('Could not read the model catalogue ($error).'));
    }
  }

  /// A row missing an id is not a model anyone could select, so it is
  /// skipped rather than shown with a blank where its name should be.
  OpenRouterModel? _modelFrom(Map<String, dynamic> row) {
    final id = row['id'] as String?;
    if (id == null || id.isEmpty) return null;

    final createdSeconds = row['created'];
    final createdAt = createdSeconds is num
        ? DateTime.fromMillisecondsSinceEpoch(
            (createdSeconds * 1000).round(),
            isUtc: true,
          )
        // A model OpenRouter did not date is not one this app can claim is
        // recent, so it sorts to the very back rather than the front.
        : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

    final pricing = row['pricing'];
    final promptPrice = pricing is Map ? pricing['prompt']?.toString() : null;
    final completionPrice =
        pricing is Map ? pricing['completion']?.toString() : null;
    final isFree = id.endsWith(':free') ||
        (_isZero(promptPrice) && _isZero(completionPrice));

    return OpenRouterModel(
      id: id,
      name: (row['name'] as String?)?.trim().isNotEmpty == true
          ? row['name'] as String
          : id,
      createdAt: createdAt,
      isFree: isFree,
    );
  }

  bool _isZero(String? price) {
    if (price == null) return false;
    final value = double.tryParse(price);
    return value != null && value == 0;
  }
}
