import '../../../core/utils/json_utils.dart';
import '../../categories/data/category_models.dart';

/// SAFE < 75%, WARNING 75-99%, EXCEEDED >= 100% (dihitung backend: budgetStatus()).
enum BudgetStatus {
  safe('SAFE'),
  warning('WARNING'),
  exceeded('EXCEEDED');

  const BudgetStatus(this.api);
  final String api;

  static BudgetStatus fromApi(String? value) {
    return BudgetStatus.values.firstWhere(
      (s) => s.api == value,
      orElse: () => BudgetStatus.safe,
    );
  }
}

class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.categoryId,
    required this.category,
    required this.amountLimit,
    required this.spent,
    required this.remaining,
    required this.percentUsed,
    required this.status,
  });

  final String id;
  final String categoryId;
  final CategoryRef? category;
  final double amountLimit;
  final double spent;
  final double remaining;
  final double percentUsed;
  final BudgetStatus status;

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    return BudgetItem(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String,
      category: CategoryRef.maybe(json['category']),
      amountLimit: asDouble(json['amountLimit']),
      spent: asDouble(json['spent']),
      remaining: asDouble(json['remaining']),
      percentUsed: asDouble(json['percentUsed']),
      status: BudgetStatus.fromApi(json['status'] as String?),
    );
  }
}

class BudgetSummary {
  const BudgetSummary({
    required this.totalLimit,
    required this.totalSpent,
    required this.remaining,
    required this.percentUsed,
    required this.status,
  });

  final double totalLimit;
  final double totalSpent;
  final double remaining;
  final double percentUsed;
  final BudgetStatus status;

  factory BudgetSummary.fromJson(Map<String, dynamic> json) {
    return BudgetSummary(
      totalLimit: asDouble(json['totalLimit']),
      totalSpent: asDouble(json['totalSpent']),
      remaining: asDouble(json['remaining']),
      percentUsed: asDouble(json['percentUsed']),
      status: BudgetStatus.fromApi(json['status'] as String?),
    );
  }
}

class BudgetProgress {
  const BudgetProgress({
    required this.month,
    required this.year,
    required this.summary,
    required this.items,
  });

  final int month;
  final int year;
  final BudgetSummary summary;
  final List<BudgetItem> items;

  factory BudgetProgress.fromJson(Map<String, dynamic> json) {
    final period = asMap(json['period']);
    return BudgetProgress(
      month: asInt(period['month']),
      year: asInt(period['year']),
      summary: BudgetSummary.fromJson(asMap(json['summary'])),
      items: asMapList(json['items']).map(BudgetItem.fromJson).toList(),
    );
  }
}
