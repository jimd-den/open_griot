import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/open_router_model.dart';
import '../repositories/model_catalog_repository.dart';

/// Every model OpenRouter currently publishes, newest first.
///
/// Sorting happens here rather than at the screen, because "most recent" is
/// a fact about the catalogue itself, not a display preference — anywhere
/// this list is shown should agree on what "recent" means.
final class ListAvailableModels
    implements UseCase<List<OpenRouterModel>, NoInput> {
  const ListAvailableModels(this._repository);

  final ModelCatalogRepository _repository;

  @override
  Future<Result<List<OpenRouterModel>>> call(NoInput input) async {
    final result = await _repository.listModels();
    return result.map((models) {
      final sorted = [...models]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return List<OpenRouterModel>.unmodifiable(sorted);
    });
  }
}
