import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ai_compansion/data/credentials/credential_store.dart';
import 'package:ai_compansion/data/credentials/web_credential_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WebCredentialStore', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
    });

    test('stores and reads api key by provider', () async {
      final store = WebCredentialStore();
      await store.setApiKey('openai', 'sk-test');
      expect(await store.getApiKey('openai'), 'sk-test');
      expect(credentialStorageKey('openai'), 'openai_api_key');
    });

    test('deleteApiKey removes value', () async {
      final store = WebCredentialStore();
      await store.setApiKey('openai', 'sk-test');
      await store.deleteApiKey('openai');
      expect(await store.getApiKey('openai'), isNull);
    });
  });
}
