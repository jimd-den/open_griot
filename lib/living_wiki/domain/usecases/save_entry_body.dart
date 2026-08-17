import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/wiki_entry.dart';
import '../repositories/living_wiki_repository.dart';

class SaveEntryBodyInput {
  const SaveEntryBodyInput({required this.entry, required this.body});

  final WikiEntry entry;
  final String body;
}

/// Commits an edit to an article's body.
///
/// This is the moment a `HISTORIFIED WIKI` badge becomes `AUTHORED WIKI`: the
/// transcript a chain produced and a document a person has worked on are
/// different things, and [WikiEntry.edited] is what tells them apart.
final class SaveEntryBody implements UseCase<WikiEntry, SaveEntryBodyInput> {
  const SaveEntryBody(this._repository);

  final LivingWikiRepository _repository;

  @override
  Future<Result<WikiEntry>> call(SaveEntryBodyInput input) =>
      _repository.saveEntry(
        input.entry.copyWith(body: input.body, edited: true),
      );
}
