import '../../../core/utils/json_utils.dart';

/// Cerminan model Prisma `Category`. `userId == null` berarti kategori bawaan sistem.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
    required this.isSystem,
  });

  final String id;
  final String name;

  /// 'INCOME' atau 'EXPENSE'.
  final String type;
  final String icon;
  final String colorHex;
  final bool isSystem;

  bool get isExpense => type == 'EXPENSE';
  bool get isIncome => type == 'INCOME';

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? 'EXPENSE',
      icon: json['icon'] as String? ?? 'more_horiz',
      colorHex: json['colorHex'] as String? ?? '#64748B',
      isSystem: json['userId'] == null,
    );
  }
}

/// Ringkasan kategori pada relasi transaksi/anggaran.
class CategoryRef {
  const CategoryRef({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String type;
  final String icon;
  final String colorHex;

  factory CategoryRef.fromJson(Map<String, dynamic> json) {
    return CategoryRef(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? 'EXPENSE',
      icon: json['icon'] as String? ?? 'more_horiz',
      colorHex: json['colorHex'] as String? ?? '#64748B',
    );
  }

  static CategoryRef? maybe(dynamic json) {
    if (json == null) return null;
    return CategoryRef.fromJson(asMap(json));
  }
}
