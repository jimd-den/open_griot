import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/terminal_scheme.dart';
import '../repositories/theme_repository.dart';

/// Recall whichever scheme was chosen on a previous launch.
final class ReadSelectedScheme implements UseCase<TerminalScheme, NoInput> {
  const ReadSelectedScheme(this._repository);

  final ThemeRepository _repository;

  @override
  Future<Result<TerminalScheme>> call(NoInput input) =>
      _repository.loadSelectedScheme();
}
