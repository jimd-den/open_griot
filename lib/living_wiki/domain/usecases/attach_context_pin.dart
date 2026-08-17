import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/wiki_entry.dart';
import '../repositories/living_wiki_repository.dart';

class AttachContextPinInput {
  const AttachContextPinInput({required this.entry, required this.label});

  final WikiEntry entry;
  final String label;
}

/// Pins an entity to an article, the way a detective pins evidence to a
/// corkboard: every query made from here on factors it in.
final class AttachContextPin
    implements UseCase<WikiEntry, AttachContextPinInput> {
  const AttachContextPin(this._repository);

  final LivingWikiRepository _repository;

  @override
  Future<Result<WikiEntry>> call(AttachContextPinInput input) {
    final label = input.label.trim().toUpperCase();
    if (label.isEmpty) {
      return Future.value(const Err(ParseFailure('stderr: empty pin')));
    }
    if (input.entry.pins.contains(label)) {
      return Future.value(Ok(input.entry));
    }
    return _repository.saveEntry(
      input.entry.copyWith(pins: [...input.entry.pins, label]),
    );
  }
}
