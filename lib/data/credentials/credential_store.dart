abstract class CredentialStore {
  Future<String?> getApiKey(String provider);
  Future<void> setApiKey(String provider, String key);
  Future<void> deleteApiKey(String provider);
}

String credentialStorageKey(String provider) => '${provider}_api_key';
