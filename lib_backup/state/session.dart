import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/api_client.dart';
import '../api/api_services.dart';

/// Tracks whether the user is signed in. The token is stored in encrypted device storage.
class Session extends ChangeNotifier {
  Session({
    required ApiClient api,
    required AuthApi auth,
    required FlutterSecureStorage storage,
  })  : _api = api,
        _auth = auth,
        _storage = storage;

  static const _tokenKey = 'access_token';

  final ApiClient _api;
  final AuthApi _auth;
  final FlutterSecureStorage _storage;

  String? _token;
  bool _restored = false;

  /// False until the saved token has been read at startup.
  bool get isRestored => _restored;
  bool get isLoggedIn => _token != null;

  Future<void> restore() async {
    _token = await _storage.read(key: _tokenKey);
    _api.setToken(_token);
    _restored = true;
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    await _save(await _auth.login(email: email, password: password));
  }

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    await _save(await _auth.register(
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
    ));
  }

  Future<void> logout() async {
    _token = null;
    _api.setToken(null);
    await _storage.delete(key: _tokenKey);
    notifyListeners();
  }

  Future<void> _save(String token) async {
    _token = token;
    _api.setToken(token);
    await _storage.write(key: _tokenKey, value: token);
    notifyListeners();
  }
}
