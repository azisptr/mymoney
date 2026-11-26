import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'bill_models.dart';

final billRepositoryProvider = Provider<BillRepository>((ref) {
  return BillRepository(ref.watch(dioProvider));
});

final recurringBillsProvider = FutureProvider<List<RecurringBill>>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(billRepositoryProvider).list();
});

class BillRepository {
  BillRepository(this._dio);

  final Dio _dio;

  Future<List<RecurringBill>> list() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.recurringBills);
      return asMapList(res.data).map(RecurringBill.fromJson).toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> create({
    required String name,
    required double amount,
    required BillingCycle cycle,
    required DateTime nextDueDate,
    String? categoryId,
    String? walletId,
  }) async {
    try {
      await _dio.post<dynamic>(ApiConstants.recurringBills, data: {
        'name': name,
        'amount': amount,
        'cycle': cycle.api,
        'nextDueDate': DateFormatter.toApiDate(nextDueDate),
        if (categoryId != null) 'categoryId': categoryId,
        if (walletId != null) 'walletId': walletId,
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Tandai lunas: backend mencatat transaksi EXPENSE dan memajukan jatuh tempo.
  Future<void> pay(String id, {String? walletId}) async {
    try {
      await _dio.post<dynamic>(
        '${ApiConstants.recurringBills}/$id/pay',
        data: {if (walletId != null) 'walletId': walletId},
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete<dynamic>('${ApiConstants.recurringBills}/$id');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
