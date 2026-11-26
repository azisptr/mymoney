import 'package:flutter/material.dart';

/// Memetakan nama ikon dari backend (string Material icon) ke IconData.
/// Nama ikon di seed backend dan ikon dompet harus ada di peta ini.
class IconMapper {
  IconMapper._();

  static const Map<String, IconData> _icons = {
    // Kategori pengeluaran
    'restaurant': Icons.restaurant,
    'directions_car': Icons.directions_car,
    'shopping_bag': Icons.shopping_bag,
    'receipt_long': Icons.receipt_long,
    'movie': Icons.movie,
    'favorite': Icons.favorite,
    'school': Icons.school,
    'home': Icons.home,
    'more_horiz': Icons.more_horiz,
    // Kategori pemasukan
    'payments': Icons.payments,
    'card_giftcard': Icons.card_giftcard,
    'work': Icons.work,
    'trending_up': Icons.trending_up,
    'add_circle': Icons.add_circle,
    // Dompet & target tabungan
    'account_balance': Icons.account_balance,
    'account_balance_wallet': Icons.account_balance_wallet,
    'savings': Icons.savings,
    'phone_android': Icons.phone_android,
    'credit_card': Icons.credit_card,
    'flight': Icons.flight,
    'laptop': Icons.laptop,
    'two_wheeler': Icons.two_wheeler,
    'beach_access': Icons.beach_access,
    'celebration': Icons.celebration,
    'flag': Icons.flag,
    // Tambahan umum untuk kategori kustom
    'coffee': Icons.coffee,
    'pets': Icons.pets,
    'fitness_center': Icons.fitness_center,
    'bolt': Icons.bolt,
    'wifi': Icons.wifi,
    'local_gas_station': Icons.local_gas_station,
  };

  static IconData byName(String? name, {IconData fallback = Icons.category}) {
    if (name == null) return fallback;
    return _icons[name] ?? fallback;
  }

  /// Ikon yang boleh dipilih pengguna saat membuat kategori/dompet/target kustom.
  static List<String> get selectableNames => _icons.keys.toList();

  static IconData walletTypeIcon(String type) {
    switch (type) {
      case 'CASH':
        return Icons.payments;
      case 'BANK':
        return Icons.account_balance;
      case 'EWALLET':
        return Icons.phone_android;
      case 'INVESTMENT':
        return Icons.trending_up;
      default:
        return Icons.account_balance_wallet;
    }
  }
}
