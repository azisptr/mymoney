import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'dashboard_models.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(dioProvider));
});

final dashboardProvider = FutureProvider<DashboardData>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(dashboardRepositoryProvider).fetch();
});

class DashboardRepository {
  DashboardRepository(this._dio);

  final Dio _dio;

  Future<DashboardData> fetch() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.dashboard);
      return DashboardData.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
