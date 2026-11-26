import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'debt_models.dart';

final debtRepositoryProvider = Provider<DebtRepository>((ref) {
  return DebtRepository(ref.watch(dioProvider));
});

final debtsProvider = FutureProvider<DebtsResponse>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(debtRepositoryProvider).list();
});

class DebtRepository {
  DebtRepository(this._dio);

  final Dio _dio;

  Future<DebtsResponse> list() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.debts);
      return DebtsResponse.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> create({
    required String personName,
    String? personPhone,
    required DebtType type,
    required double totalAmount,
    DateTime? dueDate,
    String? note,
  }) async {
    try {
      await _dio.post<dynamic>(ApiConstants.debts, data: {
        'personName': personName,
        if (personPhone != null && personPhone.trim().isNotEmpty)
          'personPhone': personPhone.trim(),
        'type': type.api,
        'totalAmount': totalAmount,
        if (dueDate != null) 'dueDate': DateFormatter.toApiDate(dueDate),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Catat cicilan; backend memperbarui status (OPEN/PARTIAL/PAID) dan saldo dompet.
  Future<void> addPayment({
    required String debtId,
    required String walletId,
    required double amount,
    String? note,
  }) async {
    try {
      await _dio.post<dynamic>('${ApiConstants.debts}/$debtId/payments', data: {
        'walletId': walletId,
        'amount': amount,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete<dynamic>('${ApiConstants.debts}/$id');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
