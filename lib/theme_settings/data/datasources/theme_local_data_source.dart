import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/terminal_scheme_model.dart';

/// The only place the chosen scheme is written to disk.
abstract interface class ThemeLocalDataSource {
  /// Null means nothing has ever been chosen.
  Future<TerminalSchemeModel?> readSelectedScheme();
  Future<void> writeSelectedScheme(TerminalSchemeModel scheme);
}

class SharedPrefsThemeDataSource implements ThemeLocalDataSource {
  const SharedPrefsThemeDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'griot.theme_settings.selected_scheme';

  @override
  Future<TerminalSchemeModel?> readSelectedScheme() async {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;

    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;

    return TerminalSchemeModel.fromJson(decoded);
  }

  @override
  Future<void> writeSelectedScheme(TerminalSchemeModel scheme) async {
    await _prefs.setString(_key, jsonEncode(scheme.toJson()));
  }
}
