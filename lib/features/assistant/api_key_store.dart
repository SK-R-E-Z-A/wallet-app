import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the user's Gemini key. Listeners run when it changes.
abstract class ApiKeyStore extends ChangeNotifier {
  Future<String?> read();

  /// Saves [key], or removes the saved key when null.
  Future<void> write(String? key);
}

/// Keeps the key in the operating system's encrypted storage, outside the
/// database, so it never ends up in a backup.
class SecureApiKeyStore extends ApiKeyStore {
  static const _name = 'gemini_api_key';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _name);

  @override
  Future<void> write(String? key) async {
    if (key == null) {
      await _storage.delete(key: _name);
    } else {
      await _storage.write(key: _name, value: key);
    }
    notifyListeners();
  }
}
