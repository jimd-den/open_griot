import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/entities/terminal_scheme.dart';
import '../../domain/repositories/theme_repository.dart';
import '../../domain/usecases/list_preset_schemes.dart';
import '../datasources/theme_local_data_source.dart';
import '../models/terminal_scheme_model.dart';

class ThemeRepositoryImpl implements ThemeRepository {
  const ThemeRepositoryImpl(this._local);

  final ThemeLocalDataSource _local;

  @override
  Future<Result<TerminalScheme>> loadSelectedScheme() async {
    try {
      final stored = await _local.readSelectedScheme();

      // Nothing chosen yet is not a fault — it is every device on its first
      // launch, and the honest answer is GRIOT's own original look.
      return Ok(stored?.toEntity() ?? ListPresetSchemes.famicom);
    } catch (error) {
      return Err(StorageFailure('Could not read your saved theme ($error).'));
    }
  }

  @override
  Future<Result<TerminalScheme>> saveSelectedScheme(
    TerminalScheme scheme,
  ) async {
    try {
      await _local.writeSelectedScheme(TerminalSchemeModel.fromEntity(scheme));
      return Ok(scheme);
    } catch (error) {
      return Err(StorageFailure('Could not save your theme ($error).'));
    }
  }
}
