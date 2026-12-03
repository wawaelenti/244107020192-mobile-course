import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../config/endpoint_policy.dart';

class AuthSession {
  const AuthSession({required this.access, required this.refresh});
  final String access;
  final String refresh;
}

abstract interface class SessionRepository {
  Future<AuthSession> login({required String email, required String password});
  Future<AuthSession> refresh(String refreshToken);
}

class AuthRepository implements SessionRepository {
  AuthRepository({String baseUrl = AppConfig.apiBaseUrl, Dio? client}) {
    final policy = EndpointPolicy(baseUrl);
    _client = client ?? policy.createClient(baseUrl);
    _client.options.baseUrl = baseUrl;
    _client.options.followRedirects = false;
    _client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          try {
            policy.check(options.uri);
            handler.next(options);
          } catch (_) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                message: 'Authentication endpoint rejected.',
              ),
            );
          }
        },
      ),
    );
  }
  late final Dio _client;

  @override
  Future<AuthSession> login({required String email, required String password}) {
    if (!email.trim().contains('@') || password.isEmpty) {
      throw const AuthException();
    }
    return _request('/auth/login', {
      'email': email.trim(),
      'password': password,
    });
  }

  @override
  Future<AuthSession> refresh(String refreshToken) {
    if (refreshToken.isEmpty) throw const AuthException();
    return _request('/auth/refresh', {'refresh_token': refreshToken});
  }

  Future<AuthSession> _request(String path, Map<String, String> body) async {
    try {
      final response = await _client.post<Object?>(path, data: body);
      final data = response.data;
      if (response.statusCode != 200 || data is! Map) {
        throw const AuthException();
      }
      final access = data['access_token'];
      final refresh = data['refresh_token'];
      if (access is! String ||
          access.trim().isEmpty ||
          refresh is! String ||
          refresh.trim().isEmpty) {
        throw const AuthException();
      }
      return AuthSession(access: access, refresh: refresh);
    } catch (_) {
      // No request bodies, server messages, URLs or credentials in UI/logs.
      throw const AuthException();
    }
  }
}

class AuthException implements Exception {
  const AuthException();
  @override
  String toString() => 'Login atau pembaruan sesi gagal. Silakan coba kembali.';
}
