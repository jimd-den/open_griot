import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/result.dart';
import '../entities/wiki_entity.dart';

/// Writes the dossier for an entity nobody has tapped before.
///
/// Kept apart from [LivingWikiRepository]: the repository is memory, this is
/// the one thing in the wiki that thinks. Splitting them is what let
/// [ResolveEntity] ask "do we already know this?" before ever spending a
/// token asking the mainframe.
abstract interface class EntityOracle {
  /// [context] is the article text the link was tapped in, so the dossier is
  /// grounded in what was actually being read rather than the bare label.
  Future<Result<WikiEntity>> generate({
    required String label,
    required String context,
    required PipeCredentials credentials,
  });
}
