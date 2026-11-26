import '../../../core/utils/json_utils.dart';

/// Cerminan model Prisma `Wallet` + enum `WalletType`.
enum WalletType {
  cash('CASH', 'Tunai'),
  bank('BANK', 'Bank'),
  ewallet('EWALLET', 'E-Wallet'),
  investment('INVESTMENT', 'Investasi');

  const WalletType(this.api, this.label);
  final String api;
  final String label;

  static WalletType fromApi(String? value) {
    return WalletType.values.firstWhere(
      (t) => t.api == value,
      orElse: () => WalletType.bank,
    );
  }
}

class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.icon,
    required this.colorHex,
    required this.isIncludedInNetWorth,
  });

  final String id;
  final String name;
  final WalletType type;
  final double balance;
  final String? icon;
  final String? colorHex;
  final bool isIncludedInNetWorth;

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      type: WalletType.fromApi(json['type'] as String?),
      balance: asDouble(json['balance']),
      icon: json['icon'] as String?,
      colorHex: json['colorHex'] as String?,
      isIncludedInNetWorth: json['isIncludedInNetWorth'] as bool? ?? true,
    );
  }
}

/// Ringkasan dompet pada relasi transaksi (`TRANSACTION_INCLUDE`).
class WalletRef {
  const WalletRef({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
  });

  final String id;
  final String name;
  final WalletType type;
  final String? icon;
  final String? colorHex;

  factory WalletRef.fromJson(Map<String, dynamic> json) {
    return WalletRef(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      type: WalletType.fromApi(json['type'] as String?),
      icon: json['icon'] as String?,
      colorHex: json['colorHex'] as String?,
    );
  }
}

class WalletsResponse {
  const WalletsResponse({required this.netWorth, required this.wallets});

  final double netWorth;
  final List<Wallet> wallets;

  factory WalletsResponse.fromJson(Map<String, dynamic> json) {
    return WalletsResponse(
      netWorth: asDouble(json['netWorth']),
      wallets: asMapList(json['wallets']).map(Wallet.fromJson).toList(),
    );
  }
}
