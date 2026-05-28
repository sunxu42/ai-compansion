import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:ai_compansion/data/credentials/credential_store.dart';

class SecureCredentialStore implements CredentialStore {
  SecureCredentialStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> getApiKey(String provider) {
    return _storage.read(key: credentialStorageKey(provider));
  }

  @override
  Future<void> setApiKey(String provider, String key) {
    return _storage.write(key: credentialStorageKey(provider), value: key);
  }

  @override
  Future<void> deleteApiKey(String provider) {
    return _storage.delete(key: credentialStorageKey(provider));
  }
}
