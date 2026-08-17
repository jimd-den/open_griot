import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/wiki_entity.dart';
import '../repositories/entity_oracle.dart';
import '../repositories/living_wiki_repository.dart';

class ResolveEntityInput {
  const ResolveEntityInput({
    required this.label,
    required this.context,
    required this.credentials,
  });

  final String label;

  /// The article text around the tapped link, so a generated dossier is
  /// grounded in what was actually being read.
  final String context;

  final PipeCredentials credentials;
}

/// The whole of "generates its page on first tap".
///
/// A memory lookup first, a mainframe call only when that comes back empty —
/// so re-tapping a link that has already been resolved costs nothing and
/// never asks the same question of the model twice.
final class ResolveEntity implements UseCase<WikiEntity, ResolveEntityInput> {
  const ResolveEntity(this._repository, this._oracle);

  final LivingWikiRepository _repository;
  final EntityOracle _oracle;

  @override
  Future<Result<WikiEntity>> call(ResolveEntityInput input) async {
    final label = input.label.trim();
    if (label.isEmpty) {
      return const Err(ParseFailure('stderr: empty entity label'));
    }

    final existing = await _repository.findEntity(label);
    if (existing case Err(:final failure)) return Err(failure);
    final found = (existing as Ok<WikiEntity?>).value;
    if (found != null) return Ok(found);

    if (!input.credentials.isUsable) {
      return const Err(
        CredentialFailure('No key yet. Set one in the key panel.'),
      );
    }

    final generated = await _oracle.generate(
      label: label,
      context: input.context,
      credentials: input.credentials,
    );

    return switch (generated) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => _repository.saveEntity(value),
    };
  }
}
