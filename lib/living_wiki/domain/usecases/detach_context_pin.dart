import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/wiki_entry.dart';
import '../repositories/living_wiki_repository.dart';

class DetachContextPinInput {
  const DetachContextPinInput({required this.entry, required this.label});

  final WikiEntry entry;
  final String label;
}

final class DetachContextPin
    implements UseCase<WikiEntry, DetachContextPinInput> {
  const DetachContextPin(this._repository);

  final LivingWikiRepository _repository;

  @override
  Future<Result<WikiEntry>> call(DetachContextPinInput input) =>
      _repository.saveEntry(
        input.entry.copyWith(
          pins: input.entry.pins
              .where((pin) => pin != input.label)
              .toList(growable: false),
        ),
      );
}
