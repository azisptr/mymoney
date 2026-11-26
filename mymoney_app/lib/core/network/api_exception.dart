import 'package:dio/dio.dart';

/// Error terstruktur yang aman ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;

  /// Ubah error apa pun (terutama DioException) menjadi pesan Indonesia yang ramah.
  static ApiException from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        final raw = data['message'];
        final text = raw is List ? raw.join('\n') : raw.toString();
        return ApiException(text, statusCode: status);
      }
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return ApiException('Koneksi ke server timeout. Coba lagi.', statusCode: status);
        case DioExceptionType.connectionError:
          return ApiException(
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
            statusCode: status,
          );
        default:
          return ApiException(
            status == null ? 'Terjadi kesalahan jaringan.' : 'Terjadi kesalahan (kode $status).',
            statusCode: status,
          );
      }
    }
    return ApiException('Terjadi kesalahan: $error');
  }

  static String messageOf(Object error) => from(error).message;
}
