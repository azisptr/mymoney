import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'intelligence_models.dart';

final intelligenceRepositoryProvider = Provider<IntelligenceRepository>((ref) {
  return IntelligenceRepository(ref.watch(dioProvider));
});

final insightsProvider = FutureProvider<InsightsResponse>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(intelligenceRepositoryProvider).fetch();
});

class IntelligenceRepository {
  IntelligenceRepository(this._dio);

  final Dio _dio;

  Future<InsightsResponse> fetch() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.insights);
      return InsightsResponse.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Memicu analisis AI baru (agregasi SQL -> Gemini -> cache di database).
  Future<InsightsResponse> generate() async {
    try {
      final res = await _dio.post<dynamic>(ApiConstants.insightsGenerate);
      return InsightsResponse.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
