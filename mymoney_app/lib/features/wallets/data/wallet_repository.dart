import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'wallet_models.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(ref.watch(dioProvider));
});

/// Daftar dompet + Net Worth. Dibuang otomatis saat pengguna berganti.
final walletsProvider = FutureProvider<WalletsResponse>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(walletRepositoryProvider).fetch();
});

class WalletRepository {
  WalletRepository(this._dio);

  final Dio _dio;

  Future<WalletsResponse> fetch() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.wallets);
      return WalletsResponse.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<Wallet> create({
    required String name,
    required WalletType type,
    required double balance,
    String? colorHex,
  }) async {
    try {
      final res = await _dio.post<dynamic>(ApiConstants.wallets, data: {
        'name': name,
        'type': type.api,
        'balance': balance,
        if (colorHex != null) 'colorHex': colorHex,
        'icon': _defaultIcon(type),
      });
      return Wallet.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> update(String id, {String? name, WalletType? type}) async {
    try {
      await _dio.patch<dynamic>('${ApiConstants.wallets}/$id', data: {
        if (name != null) 'name': name,
        if (type != null) 'type': type.api,
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete<dynamic>('${ApiConstants.wallets}/$id');
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  String _defaultIcon(WalletType type) {
    switch (type) {
      case WalletType.cash:
        return 'payments';
      case WalletType.bank:
        return 'account_balance';
      case WalletType.ewallet:
        return 'phone_android';
      case WalletType.investment:
        return 'trending_up';
    }
  }
}
