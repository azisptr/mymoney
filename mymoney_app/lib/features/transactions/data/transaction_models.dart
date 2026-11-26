import '../../../core/utils/json_utils.dart';
import '../../categories/data/category_models.dart';
import '../../wallets/data/wallet_models.dart';

/// Cerminan enum Prisma `TransactionType`.
enum TransactionType {
  income('INCOME', 'Pemasukan'),
  expense('EXPENSE', 'Pengeluaran'),
  transfer('TRANSFER', 'Transfer');

  const TransactionType(this.api, this.label);
  final String api;
  final String label;

  static TransactionType fromApi(String? value) {
    return TransactionType.values.firstWhere(
      (t) => t.api == value,
      orElse: () => TransactionType.expense,
    );
  }
}

/// Cerminan model Prisma `Transaction` beserta relasi (`TRANSACTION_INCLUDE`).
class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.walletId,
    required this.targetWalletId,
    required this.categoryId,
    required this.transactionDate,
    required this.note,
    required this.attachmentUrl,
    required this.isAiGenerated,
    required this.category,
    required this.wallet,
    required this.targetWallet,
  });

  final String id;
  final TransactionType type;
  final double amount;
  final String walletId;
  final String? targetWalletId;
  final String? categoryId;
  final DateTime transactionDate;
  final String? note;
  final String? attachmentUrl;
  final bool isAiGenerated;
  final CategoryRef? category;
  final WalletRef? wallet;
  final WalletRef? targetWallet;

  /// Judul tampilan: catatan, atau nama kategori, atau label tipe.
  String get title {
    if (note != null && note!.trim().isNotEmpty) return note!.trim();
    if (type == TransactionType.transfer) {
      return 'Transfer ${wallet?.name ?? ''} → ${targetWallet?.name ?? ''}';
    }
    return category?.name ?? type.label;
  }

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      id: json['id'] as String,
      type: TransactionType.fromApi(json['type'] as String?),
      amount: asDouble(json['amount']),
      walletId: json['walletId'] as String,
      targetWalletId: json['targetWalletId'] as String?,
      categoryId: json['categoryId'] as String?,
      transactionDate: asDate(json['transactionDate']),
      note: json['note'] as String?,
      attachmentUrl: json['attachmentUrl'] as String?,
      isAiGenerated: json['isAiGenerated'] as bool? ?? false,
      category: CategoryRef.maybe(json['category']),
      wallet: json['wallet'] == null ? null : WalletRef.fromJson(asMap(json['wallet'])),
      targetWallet:
          json['targetWallet'] == null ? null : WalletRef.fromJson(asMap(json['targetWallet'])),
    );
  }
}

class TransactionsPage {
  const TransactionsPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
    this.isLoadingMore = false,
  });

  final List<TransactionItem> items;
  final int page;
  final int totalPages;
  final int total;
  final bool isLoadingMore;

  bool get hasMore => page < totalPages;

  TransactionsPage copyWith({
    List<TransactionItem>? items,
    int? page,
    int? totalPages,
    int? total,
    bool? isLoadingMore,
  }) {
    return TransactionsPage(
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  factory TransactionsPage.fromJson(Map<String, dynamic> json) {
    final meta = asMap(json['meta']);
    return TransactionsPage(
      items: asMapList(json['items']).map(TransactionItem.fromJson).toList(),
      page: asInt(meta['page']),
      totalPages: asInt(meta['totalPages']),
      total: asInt(meta['total']),
    );
  }
}

/// Filter riwayat transaksi (dipetakan ke query `GET /transactions`).
class TransactionFilter {
  const TransactionFilter({this.type, this.categoryId, this.search = ''});

  final TransactionType? type;
  final String? categoryId;
  final String search;

  bool get isActive => type != null || categoryId != null || search.trim().isNotEmpty;

  TransactionFilter copyWith({
    TransactionType? type,
    String? categoryId,
    String? search,
    bool clearType = false,
    bool clearCategory = false,
  }) {
    return TransactionFilter(
      type: clearType ? null : (type ?? this.type),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      search: search ?? this.search,
    );
  }
}

/// Hasil ekstraksi AI (`ai-parse` dan `scan-receipt`).
class ParsedTransaction {
  const ParsedTransaction({
    required this.type,
    required this.amount,
    required this.suggestedCategoryId,
    required this.suggestedWalletId,
    required this.merchantOrNote,
    required this.transactionDate,
    required this.attachmentUrl,
  });

  final TransactionType type;
  final double amount;
  final String? suggestedCategoryId;
  final String? suggestedWalletId;
  final String merchantOrNote;
  final DateTime transactionDate;
  final String? attachmentUrl;

  factory ParsedTransaction.fromJson(Map<String, dynamic> json) {
    return ParsedTransaction(
      type: TransactionType.fromApi(json['type'] as String?),
      amount: asDouble(json['amount']),
      suggestedCategoryId: json['suggestedCategoryId'] as String?,
      suggestedWalletId: json['suggestedWalletId'] as String?,
      merchantOrNote: json['merchantOrNote'] as String? ?? '',
      transactionDate: asDate(json['transactionDate']),
      attachmentUrl: json['attachmentUrl'] as String?,
    );
  }
}

/// Data formulir transaksi sebelum dikirim ke backend (`CreateTransactionDto`).
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.amount,
    required this.walletId,
    this.targetWalletId,
    this.categoryId,
    required this.date,
    this.note = '',
    this.attachmentUrl,
    this.isAiGenerated = false,
  });

  final TransactionType type;
  final double amount;
  final String walletId;
  final String? targetWalletId;
  final String? categoryId;
  final DateTime date;
  final String note;
  final String? attachmentUrl;
  final bool isAiGenerated;

  Map<String, dynamic> toCreateJson() {
    final isTransfer = type == TransactionType.transfer;
    return {
      'type': type.api,
      'amount': amount,
      'walletId': walletId,
      if (isTransfer && targetWalletId != null) 'targetWalletId': targetWalletId,
      if (!isTransfer && categoryId != null) 'categoryId': categoryId,
      'transactionDate': date.toUtc().toIso8601String(),
      if (note.trim().isNotEmpty) 'note': note.trim(),
      if (attachmentUrl != null) 'attachmentUrl': attachmentUrl,
      if (isAiGenerated) 'isAiGenerated': true,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    final isTransfer = type == TransactionType.transfer;
    return {
      'type': type.api,
      'amount': amount,
      'walletId': walletId,
      if (isTransfer && targetWalletId != null) 'targetWalletId': targetWalletId,
      if (!isTransfer && categoryId != null) 'categoryId': categoryId,
      'transactionDate': date.toUtc().toIso8601String(),
      'note': note.trim(),
    };
  }
}
