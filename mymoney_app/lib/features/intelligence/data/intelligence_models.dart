import '../../../core/utils/json_utils.dart';

class InsightRecommendation {
  const InsightRecommendation({
    required this.title,
    required this.description,
    required this.estimatedMonthlySaving,
  });

  final String title;
  final String description;
  final double estimatedMonthlySaving;

  factory InsightRecommendation.fromJson(Map<String, dynamic> json) {
    return InsightRecommendation(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      estimatedMonthlySaving: asDouble(json['estimatedMonthlySaving']),
    );
  }
}

/// Cerminan model Prisma `AiInsight` (di-cache backend).
class AiInsight {
  const AiInsight({
    required this.id,
    required this.periodLabel,
    required this.healthScore,
    required this.summaryText,
    required this.recommendations,
    required this.createdAt,
  });

  final String id;
  final String periodLabel;
  final int healthScore;
  final String summaryText;
  final List<InsightRecommendation> recommendations;
  final DateTime createdAt;

  factory AiInsight.fromJson(Map<String, dynamic> json) {
    return AiInsight(
      id: json['id'] as String,
      periodLabel: json['periodLabel'] as String? ?? '',
      healthScore: asInt(json['healthScore']),
      summaryText: json['summaryText'] as String? ?? '',
      recommendations:
          asMapList(json['recommendations']).map(InsightRecommendation.fromJson).toList(),
      createdAt: asDate(json['createdAt']),
    );
  }
}

class ExpenseCategoryShare {
  const ExpenseCategoryShare({
    required this.name,
    required this.colorHex,
    required this.total,
    required this.percent,
  });

  final String name;
  final String colorHex;
  final double total;
  final double percent;

  factory ExpenseCategoryShare.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryShare(
      name: json['name'] as String? ?? '',
      colorHex: json['colorHex'] as String? ?? '#64748B',
      total: asDouble(json['total']),
      percent: asDouble(json['percent']),
    );
  }
}

class InsightMetrics {
  const InsightMetrics({
    required this.label,
    required this.month,
    required this.year,
    required this.income,
    required this.expense,
    required this.net,
    required this.savingsRatio,
    required this.expenseChangePercent,
    required this.transactionCount,
    required this.dailyAverageExpense,
    required this.expenseBreakdown,
    required this.budgetExceeded,
    required this.budgetCount,
    required this.debtOutstanding,
  });

  final String label;
  final int month;
  final int year;
  final double income;
  final double expense;
  final double net;
  final double? savingsRatio;
  final double? expenseChangePercent;
  final int transactionCount;
  final double dailyAverageExpense;
  final List<ExpenseCategoryShare> expenseBreakdown;
  final int budgetExceeded;
  final int budgetCount;
  final double debtOutstanding;

  factory InsightMetrics.fromJson(Map<String, dynamic> json) {
    final period = asMap(json['period']);
    final budget = asMap(json['budget']);
    return InsightMetrics(
      label: period['label'] as String? ?? '',
      month: asInt(period['month']),
      year: asInt(period['year']),
      income: asDouble(json['income']),
      expense: asDouble(json['expense']),
      net: asDouble(json['net']),
      savingsRatio: asDoubleOrNull(json['savingsRatio']),
      expenseChangePercent: asDoubleOrNull(json['expenseChangePercent']),
      transactionCount: asInt(json['transactionCount']),
      dailyAverageExpense: asDouble(json['dailyAverageExpense']),
      expenseBreakdown:
          asMapList(json['expenseBreakdown']).map(ExpenseCategoryShare.fromJson).toList(),
      budgetExceeded: asInt(budget['exceeded']),
      budgetCount: asInt(budget['count']),
      debtOutstanding: asDouble(json['debtOutstanding']),
    );
  }
}

/// Respons `GET/POST /intelligence/insights`: `{ insight, metrics }`.
class InsightsResponse {
  const InsightsResponse({required this.insight, required this.metrics});

  final AiInsight? insight;
  final InsightMetrics metrics;

  factory InsightsResponse.fromJson(Map<String, dynamic> json) {
    return InsightsResponse(
      insight: json['insight'] == null ? null : AiInsight.fromJson(asMap(json['insight'])),
      metrics: InsightMetrics.fromJson(asMap(json['metrics'])),
    );
  }
}
