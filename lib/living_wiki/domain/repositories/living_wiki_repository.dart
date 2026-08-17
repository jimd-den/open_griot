import '../../../foundation/result.dart';
import '../entities/wiki_entity.dart';
import '../entities/wiki_entry.dart';

/// Local storage for the wiki: every article, and every entity a `[[LINK]]`
/// has ever resolved to.
abstract interface class LivingWikiRepository {
  /// Newest first — the order the query history reads in.
  Future<Result<List<WikiEntry>>> loadEntries();

  /// Mints a new numbered entry. There is no separate "create" screen: this
  /// is called exactly once per settled chain, by the archivist, which is why
  /// the number and the id are assigned here rather than by the caller.
  Future<Result<WikiEntry>> createEntry({
    required String query,
    required String body,
    required WikiEntryKind kind,
    required List<String> pins,
    String? chainId,
  });

  /// Writes an entry back — an edited body, an attached pin. The entry
  /// already exists; this never changes its id, number or query.
  Future<Result<WikiEntry>> saveEntry(WikiEntry entry);

  /// Looks an entity up by its `[[LABEL]]`. `null` means unresolved — that is
  /// the normal first-tap state, not a failure.
  Future<Result<WikiEntity?>> findEntity(String label);

  Future<Result<WikiEntity>> saveEntity(WikiEntity entity);
}
