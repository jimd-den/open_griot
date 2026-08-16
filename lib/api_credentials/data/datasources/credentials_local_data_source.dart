import 'package:shared_preferences/shared_preferences.dart';

/// The only place the API key is written down.
///
/// # An honest note about safety
///
/// This stores the key in the device's ordinary preferences, not in the
/// hardware-backed keychain. On a normal phone that is private to this app,
/// which is enough for a personal tool holding a key the user can revoke in
/// one click from OpenRouter's dashboard.
///
/// It would not be enough for a shared or rooted device. Because every read
/// and write passes through this one file, upgrading to secure storage later
/// means changing this class alone.
abstract interface class CredentialsLocalDataSource {
  Future<String?> readApiKey();
  Future<String?> readModelId();
  Future<void> write({required String apiKey, required String modelId});
}

class SharedPrefsCredentialsDataSource implements CredentialsLocalDataSource {
  const SharedPrefsCredentialsDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String _apiKeyKey = 'griot.credentials.api_key';
  static const String _modelIdKey = 'griot.credentials.model_id';

  @override
  Future<String?> readApiKey() async => _prefs.getString(_apiKeyKey);

  @override
  Future<String?> readModelId() async => _prefs.getString(_modelIdKey);

  @override
  Future<void> write({
    required String apiKey,
    required String modelId,
  }) async {
    await _prefs.setString(_apiKeyKey, apiKey);
    await _prefs.setString(_modelIdKey, modelId);
  }
}
