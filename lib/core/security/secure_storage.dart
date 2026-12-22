import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keychain / Keystore backed storage for session data and remote tokens.
/// Nothing sensitive is written to SharedPreferences.
class SecureStore {
  SecureStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
              mOptions: MacOsOptions(
                // Works without a signing team / keychain-sharing entitlement.
                usesDataProtectionKeychain: false,
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  static const kSession = 'hh.session';
  static const kRemoteSession = 'hh.remote_session';

  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {/* storage unavailable: session simply won't persist */}
  }

  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }
}
