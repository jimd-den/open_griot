import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/debate_chain.dart';
import '../repositories/thinktank_repository.dart';

/// Every chain ever run, newest first. This is the index the query history
/// renders — and, because a history card mounts as a wiki article, it is also
/// the wiki's table of contents.
final class ListChains implements UseCase<List<DebateChain>, NoInput> {
  const ListChains(this._repository);

  final ThinktankRepository _repository;

  @override
  Future<Result<List<DebateChain>>> call(NoInput input) =>
      _repository.loadChains();
}
