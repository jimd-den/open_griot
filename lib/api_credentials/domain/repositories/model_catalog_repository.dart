import '../../../foundation/result.dart';
import '../entities/open_router_model.dart';

/// OpenRouter's own list of models, as GRIOT is allowed to read it — no key
/// required, since the catalogue itself is public.
abstract interface class ModelCatalogRepository {
  Future<Result<List<OpenRouterModel>>> listModels();
}
