import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/terminal_scheme.dart';
import '../repositories/theme_repository.dart';

/// Remember a chosen scheme for next time.
final class SaveSelectedScheme implements UseCase<TerminalScheme, TerminalScheme> {
  const SaveSelectedScheme(this._repository);

  final ThemeRepository _repository;

  @override
  Future<Result<TerminalScheme>> call(TerminalScheme input) =>
      _repository.saveSelectedScheme(input);
}
