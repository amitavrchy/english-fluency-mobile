import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../app/config.dart';
import 'api.dart';

class AuthUser {
  AuthUser.fromJson(Map<String, dynamic> j)
    : id = j['id'] is String ? j['id'] : '',
      email = j['email'] is String ? j['email'] : '',
      name = j['name'] is String ? j['name'] : '',
      role = j['role'] is String ? j['role'] : '',
      membershipTier = j['membershipTier'] is String ? j['membershipTier'] : 'FREE',
      membershipExpiresAt = j['membershipExpiresAt'] is String ? j['membershipExpiresAt'] : null,
      isProActive = j['isProActive'] == true;
  final String id, email, name, role, membershipTier;
  final String? membershipExpiresAt;
  final bool isProActive;
  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'role': role,
    'membershipTier': membershipTier,
    'membershipExpiresAt': membershipExpiresAt,
    'isProActive': isProActive,
  };
}

class AuthState {
  const AuthState({this.token, this.user});
  final String? token;
  final AuthUser? user;
}

final authHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
final authProvider = AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends AsyncNotifier<AuthState> {
  static const tokenKey = 'accessToken', userKey = 'authUser';
  @override
  Future<AuthState> build() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(tokenKey);
    if (token == null) return const AuthState();
    AuthUser? user;
    try {
      final raw = prefs.getString(userKey);
      if (raw != null) user = AuthUser.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {}
    final cached = AuthState(token: token, user: user);
    try {
      return await _validate(cached);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _clear();
        return const AuthState();
      }
      return cached;
    } catch (_) {
      return cached;
    }
  }

  Future<AuthState> _validate(AuthState current) async {
    final data = await ApiClient(AppConfig.apiUrl, token: current.token, client: ref.read(authHttpClientProvider)).request('auth/me');
    final user = AuthUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(userKey, jsonEncode(user.toJson()));
    return AuthState(token: current.token, user: user);
  }

  Future<void> refresh() async {
    final current = state.value;
    if (current?.token == null) return;
    try {
      state = AsyncData(await _validate(current!));
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await logout();
      } else {
        rethrow;
      }
    }
  }

  Future<void> authenticate(String email, String password, {String? name}) async {
    final data = await ApiClient(
      AppConfig.apiUrl,
      client: ref.read(authHttpClientProvider),
    ).request(name == null ? 'auth/login' : 'auth/register', body: {'email': email, 'password': password, 'name': ?name});
    final token = data['accessToken'] as String;
    final user = AuthUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, token);
    await prefs.setString(userKey, jsonEncode(user.toJson()));
    state = AsyncData(AuthState(token: token, user: user));
  }

  Future<void> _clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
    await prefs.remove(userKey);
  }

  Future<void> logout() async {
    await _clear();
    state = const AsyncData(AuthState());
  }
}
