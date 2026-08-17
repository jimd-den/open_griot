import '../../../foundation/result.dart';
import '../entities/terminal_scheme.dart';

/// The promise that a chosen scheme survives closing the app.
abstract interface class ThemeRepository {
  /// Returns the FAMICOM default when nothing has ever been chosen, so
  /// callers never have to treat "no preference yet" as a special case.
  Future<Result<TerminalScheme>> loadSelectedScheme();

  Future<Result<TerminalScheme>> saveSelectedScheme(TerminalScheme scheme);
}
