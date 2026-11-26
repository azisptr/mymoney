import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'goal_models.dart';

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  return GoalRepository(ref.watch(dioProvider));
});

final goalsProvider = FutureProvider<List<SavingGoal>>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(goalRepositoryProvider).list();
});

class GoalRepository {
  GoalRepository(this._dio);

  final Dio _dio;

  Future<List<SavingGoal>> list() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.savingGoals);
      return asMapList(res.data).map(SavingGoal.fromJson).toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> create({
    required String name,
    required double targetAmount,
    DateTime? deadline,
    String? icon,
  }) async {
    try {
      await _dio.post<dynamic>(ApiConstants.savingGoals, data: {
        'name': name,
        'targetAmount': targetAmount,
        if (deadline != null) 'deadline': DateFormatter.toApiDate(deadline),
        if (icon != null) 'icon': icon,
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Pindahkan dana dari dompet ke target tabungan (atomik di backend).
  Future<void> allocate({
    required String goalId,
    required String walletId,
    required double amount,
  }) async {
    try {
      await _dio.post<dynamic>('${ApiConstants.savingGoals}/$goalId/allocate', data: {
        'walletId': walletId,
        'amount': amount,
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> delete(String id, {String? refundWalletId}) async {
    try {
      await _dio.delete<dynamic>(
        '${ApiConstants.savingGoals}/$id',
        queryParameters: {if (refundWalletId != null) 'refundWalletId': refundWalletId},
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
