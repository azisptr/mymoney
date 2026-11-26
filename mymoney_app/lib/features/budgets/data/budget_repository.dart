import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'budget_models.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository(ref.watch(dioProvider));
});

final budgetProgressProvider = FutureProvider<BudgetProgress>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(budgetRepositoryProvider).fetch();
});

class BudgetRepository {
  BudgetRepository(this._dio);

  final Dio _dio;

  Future<BudgetProgress> fetch() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.budgets);
      return BudgetProgress.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Set atau perbarui batas anggaran kategori pada bulan berjalan (upsert di backend).
  Future<void> upsert({required String categoryId, required double amountLimit}) async {
    try {
      await _dio.post<dynamic>(ApiConstants.budgets, data: {
        'categoryId': categoryId,
        'amountLimit': amountLimit,
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete<dynamic>('${ApiConstants.budgets}/$id');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
