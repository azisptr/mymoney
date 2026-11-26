import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../constants/api_constants.dart';
import '../storage/token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// Dio utama dengan interceptor Bearer token otomatis + refresh token saat 401.
final dioProvider = Provider<Dio>((ref) {
  final tokens = ref.watch(tokenStorageProvider);
  return createDio(
    tokens: tokens,
    onSessionExpired: () {
      // Dibaca saat dipanggil (bukan saat provider dibuat) agar tidak ada dependensi melingkar.
      ref.read(authControllerProvider.notifier).forceLogout();
    },
  );
});

Dio createDio(
    {required TokenStorage tokens, required void Function() onSessionExpired}) {
  final options = BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: const Duration(seconds: 60),
    sendTimeout: const Duration(seconds: 30),
    // Analisis AI bisa memakan waktu beberapa detik.
    receiveTimeout: const Duration(seconds: 60),
    headers: {'Accept': 'application/json'},
  );
  final dio = Dio(options);
  dio.interceptors.add(
    AuthInterceptor(
        dio: dio, tokens: tokens, onSessionExpired: onSessionExpired),
  );
  return dio;
}

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.dio,
    required this.tokens,
    required this.onSessionExpired,
  }) : _refreshDio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.baseUrl,
            connectTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 30),
          ),
        );

  final Dio dio;
  final TokenStorage tokens;
  final void Function() onSessionExpired;

  /// Dio terpisah tanpa interceptor untuk memanggil /auth/refresh.
  final Dio _refreshDio;

  static const String _retriedKey = 'mymoney_retried';

  bool _isAuthPath(String path) => path.contains('/auth/');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = tokens.accessToken;
    if (token != null && token.isNotEmpty && !_isAuthPath(options.path)) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = request.extra[_retriedKey] == true;

    if (!isUnauthorized || _isAuthPath(request.path) || alreadyRetried) {
      handler.next(err);
      return;
    }

    final refreshToken = tokens.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      onSessionExpired();
      handler.next(err);
      return;
    }

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        ApiConstants.refresh,
        data: {'refreshToken': refreshToken},
      );
      final data = response.data ?? <String, dynamic>{};
      final newAccess = data['accessToken'] as String?;
      final newRefresh = data['refreshToken'] as String?;
      if (newAccess == null || newRefresh == null) {
        throw DioException(
            requestOptions: request, message: 'Respons refresh tidak valid');
      }
      await tokens.save(accessToken: newAccess, refreshToken: newRefresh);

      request.headers['Authorization'] = 'Bearer $newAccess';
      request.extra[_retriedKey] = true;
      // FormData hanya boleh dikirim sekali, jadi gandakan sebelum mengulang.
      final body = request.data;
      if (body is FormData) {
        request.data = body.clone();
      }
      final retried = await dio.fetch<dynamic>(request);
      handler.resolve(retried);
    } on DioException catch (refreshError) {
      final status = refreshError.response?.statusCode;
      if (status == 401 || status == 403) {
        // Refresh token ditolak: sesi benar-benar berakhir.
        await tokens.clear();
        onSessionExpired();
      }
      handler.next(err);
    } catch (_) {
      handler.next(err);
    }
  }
}
