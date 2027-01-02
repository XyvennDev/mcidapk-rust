import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted local storage using RSA OAEP + AES-GCM (flutter_secure_storage v11).
class SecureStore {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  static const _kSessionCookie = 'mcid_session_cookie';
  static const _kThemeMode = 'mcid_theme_mode';
  static const _kPopupState = 'mcid_popup_dismiss_state';

  Future<String?> readSessionCookie() => _storage.read(key: _kSessionCookie);
  Future<void> saveSessionCookie(String cookie) =>
      _storage.write(key: _kSessionCookie, value: cookie);
  Future<void> clearSessionCookie() => _storage.delete(key: _kSessionCookie);

  Future<String?> readThemeMode() => _storage.read(key: _kThemeMode);
  Future<void> saveThemeMode(String mode) =>
      _storage.write(key: _kThemeMode, value: mode);

  Future<String?> readPopupState() => _storage.read(key: _kPopupState);
  Future<void> savePopupState(String rawJson) =>
      _storage.write(key: _kPopupState, value: rawJson);
}
