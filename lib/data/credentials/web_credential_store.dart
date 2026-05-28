import 'package:shared_preferences/shared_preferences.dart';

import 'package:ai_compansion/data/credentials/credential_store.dart';

class WebCredentialStore implements CredentialStore {
  WebCredentialStore({this._preferences});

  final SharedPreferences? _preferences;
  SharedPreferences? _cached;

  Future<SharedPreferences> get _prefs async {
    final injected = _preferences;
    if (injected != null) return injected;
    return _cached ??= await SharedPreferences.getInstance();
  }

  @override
  Future<String?> getApiKey(String provider) async {
    final prefs = await _prefs;
    return prefs.getString(credentialStorageKey(provider));
  }

  @override
  Future<void> setApiKey(String provider, String key) async {
    final prefs = await _prefs;
    await prefs.setString(credentialStorageKey(provider), key);
  }

  @override
  Future<void> deleteApiKey(String provider) async {
    final prefs = await _prefs;
    await prefs.remove(credentialStorageKey(provider));
  }
}
