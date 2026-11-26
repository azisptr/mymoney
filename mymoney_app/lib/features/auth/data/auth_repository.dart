import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/utils/json_utils.dart';
import 'auth_models.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider), ref.watch(tokenStorageProvider));
});

class AuthRepository {
  AuthRepository(this._dio, this._tokens);

  final Dio _dio;
  final TokenStorage _tokens;

  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required int paydayDate,
  }) async {
    try {
      final res = await _dio.post<dynamic>(ApiConstants.register, data: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'paydayDate': paydayDate,
      });
      return await _storeSession(AuthSession.fromJson(asMap(res.data)));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<AuthUser> login({required String email, required String password}) async {
    try {
      final res = await _dio.post<dynamic>(ApiConstants.login, data: {
        'email': email,
        'password': password,
      });
      return await _storeSession(AuthSession.fromJson(asMap(res.data)));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<AuthUser> _storeSession(AuthSession session) async {
    await _tokens.save(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session.user;
  }

  Future<AuthUser> fetchMe() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.me);
      return AuthUser.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<AuthUser> updateMe({String? fullName, int? paydayDate}) async {
    try {
      final res = await _dio.patch<dynamic>(ApiConstants.me, data: {
        if (fullName != null) 'fullName': fullName,
        if (paydayDate != null) 'paydayDate': paydayDate,
      });
      return AuthUser.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> loadTokens() => _tokens.load();

  bool get hasTokens => _tokens.hasTokens;

  Future<void> clearTokens() => _tokens.clear();
}
