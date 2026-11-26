import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'transaction_models.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.watch(dioProvider));
});

/// Filter aktif untuk layar riwayat transaksi.
final transactionFilterProvider =
    StateProvider.autoDispose<TransactionFilter>((ref) => const TransactionFilter());

/// Riwayat transaksi dengan paginasi (infinite scroll).
final transactionsPagerProvider =
    AsyncNotifierProvider.autoDispose<TransactionsPager, TransactionsPage>(
  TransactionsPager.new,
);

class TransactionsPager extends AutoDisposeAsyncNotifier<TransactionsPage> {
  static const int _pageSize = 20;

  @override
  Future<TransactionsPage> build() async {
    ref.watch(currentUserIdProvider);
    final filter = ref.watch(transactionFilterProvider);
    return ref
        .read(transactionRepositoryProvider)
        .list(filter: filter, page: 1, limit: _pageSize);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final filter = ref.read(transactionFilterProvider);
      final next = await ref
          .read(transactionRepositoryProvider)
          .list(filter: filter, page: current.page + 1, limit: _pageSize);
      state = AsyncData(
        next.copyWith(items: [...current.items, ...next.items], isLoadingMore: false),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }
}

class TransactionRepository {
  TransactionRepository(this._dio);

  final Dio _dio;

  Future<TransactionsPage> list({
    required TransactionFilter filter,
    required int page,
    required int limit,
  }) async {
    try {
      final res = await _dio.get<dynamic>(
        ApiConstants.transactions,
        queryParameters: {
          'page': page,
          'limit': limit,
          if (filter.type != null) 'type': filter.type!.api,
          if (filter.categoryId != null) 'categoryId': filter.categoryId,
          if (filter.search.trim().isNotEmpty) 'search': filter.search.trim(),
        },
      );
      return TransactionsPage.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<TransactionItem> create(TransactionDraft draft) async {
    try {
      final res = await _dio.post<dynamic>(
        ApiConstants.transactions,
        data: draft.toCreateJson(),
      );
      return TransactionItem.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<TransactionItem> update(String id, TransactionDraft draft) async {
    try {
      final res = await _dio.patch<dynamic>(
        '${ApiConstants.transactions}/$id',
        data: draft.toUpdateJson(),
      );
      return TransactionItem.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete<dynamic>('${ApiConstants.transactions}/$id');
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<ParsedTransaction> aiParse(String text) async {
    try {
      final res = await _dio.post<dynamic>(ApiConstants.aiParse, data: {'text': text});
      return ParsedTransaction.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Unggah foto struk (field multipart `receipt`). Backend mendeteksi tipe gambar sendiri.
  Future<ParsedTransaction> scanReceipt(Uint8List bytes, {String filename = 'receipt.jpg'}) async {
    try {
      final form = FormData.fromMap({
        'receipt': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final res = await _dio.post<dynamic>(ApiConstants.scanReceipt, data: form);
      return ParsedTransaction.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
