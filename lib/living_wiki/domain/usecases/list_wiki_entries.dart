import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/wiki_entry.dart';
import '../repositories/living_wiki_repository.dart';

/// Every article ever written, newest first. This is the query history list
/// and the wiki's table of contents at once — there is no second index,
/// because the chat *is* the wiki.
final class ListWikiEntries implements UseCase<List<WikiEntry>, NoInput> {
  const ListWikiEntries(this._repository);

  final LivingWikiRepository _repository;

  @override
  Future<Result<List<WikiEntry>>> call(NoInput input) =>
      _repository.loadEntries();
}
