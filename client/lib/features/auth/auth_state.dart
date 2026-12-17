import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../core/models/user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState extends ChangeNotifier {
  AuthState(this._api);

  final ApiClient _api;

  AuthStatus status = AuthStatus.unknown;
  AppUser? currentUser;
  String? lastError;

  Future<void> bootstrap() async {
    try {
      final data = await _api.get('/api/user');
      currentUser = AppUser.fromJson(data as Map<String, dynamic>);
      status = AuthStatus.authenticated;
    } on ApiException {
      status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    lastError = null;
    try {
      final data = await _api.post('/api/login', data: {
        'username': username,
        'password': password,
      });
      currentUser = AppUser.fromJson(data as Map<String, dynamic>);
      status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      lastError = e.statusCode == 401
          ? 'Kullanıcı adı veya şifre hatalı.'
          : e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String password,
    required String fullName,
    required String email,
    required String country,
    required String city,
    required String invitationCode,
    String? companyName,
  }) async {
    lastError = null;
    try {
      await _api.post('/api/register', data: {
        'username': username,
        'password': password,
        'fullName': fullName,
        'email': email,
        'country': country,
        'city': city,
        'invitationCode': invitationCode,
        if (companyName != null && companyName.isNotEmpty) 'companyName': companyName,
      });
      return true;
    } on ApiException catch (e) {
      lastError = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _api.post('/api/logout');
    } on ApiException {
      // yine de yerel oturumu temizle
    }
    await _api.clearSession();
    currentUser = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
