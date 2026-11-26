import '../../../core/utils/json_utils.dart';
import '../../transactions/data/transaction_models.dart';
import '../../wallets/data/wallet_models.dart';

/// Cerminan `AnalyticsService.dashboard()`.
class DashboardData {
  const DashboardData({
    required this.userName,
    required this.netWorth,
    required this.wallets,
    required this.cycle,
    required this.safeToSpend,
    required this.cashflow,
    required this.recentTransactions,
  });

  final String userName;
  final double netWorth;
  final List<Wallet> wallets;
  final PaydayCycleInfo cycle;
  final SafeToSpendInfo safeToSpend;
  final CashflowSummary cashflow;
  final List<TransactionItem> recentTransactions;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      userName: asMap(json['user'])['fullName'] as String? ?? '',
      netWorth: asDouble(json['netWorth']),
      wallets: asMapList(json['wallets']).map(Wallet.fromJson).toList(),
      cycle: PaydayCycleInfo.fromJson(asMap(json['cycle'])),
      safeToSpend: SafeToSpendInfo.fromJson(asMap(json['safeToSpend'])),
      cashflow: CashflowSummary.fromJson(asMap(json['cashflow'])),
      recentTransactions:
          asMapList(json['recentTransactions']).map(TransactionItem.fromJson).toList(),
    );
  }
}

class PaydayCycleInfo {
  const PaydayCycleInfo({
    required this.start,
    required this.end,
    required this.paydayDate,
    required this.daysRemaining,
    required this.totalDays,
    required this.daysElapsed,
    required this.elapsedPercent,
  });

  final DateTime start;
  final DateTime end;
  final int paydayDate;
  final int daysRemaining;
  final int totalDays;
  final int daysElapsed;
  final double elapsedPercent;

  factory PaydayCycleInfo.fromJson(Map<String, dynamic> json) {
    return PaydayCycleInfo(
      start: asDate(json['start']),
      end: asDate(json['end']),
      paydayDate: asInt(json['paydayDate']),
      daysRemaining: asInt(json['daysRemaining']),
      totalDays: asInt(json['totalDays']),
      daysElapsed: asInt(json['daysElapsed']),
      elapsedPercent: asDouble(json['elapsedPercent']),
    );
  }
}

class SafeToSpendInfo {
  const SafeToSpendInfo({
    required this.dailyAmount,
    required this.basis,
    required this.totalBudget,
    required this.spentInCycle,
    required this.liquidBalance,
    required this.unpaidBills,
    required this.unpaidBillCount,
    required this.availableAmount,
    required this.budgetRemainingPercent,
  });

  final double dailyAmount;

  /// 'BUDGET' atau 'LIQUID_BALANCE'.
  final String basis;
  final double totalBudget;
  final double spentInCycle;
  final double liquidBalance;
  final double unpaidBills;
  final int unpaidBillCount;
  final double availableAmount;
  final double? budgetRemainingPercent;

  bool get isBudgetBased => basis == 'BUDGET';

  factory SafeToSpendInfo.fromJson(Map<String, dynamic> json) {
    return SafeToSpendInfo(
      dailyAmount: asDouble(json['dailyAmount']),
      basis: json['basis'] as String? ?? 'LIQUID_BALANCE',
      totalBudget: asDouble(json['totalBudget']),
      spentInCycle: asDouble(json['spentInCycle']),
      liquidBalance: asDouble(json['liquidBalance']),
      unpaidBills: asDouble(json['unpaidBills']),
      unpaidBillCount: asInt(json['unpaidBillCount']),
      availableAmount: asDouble(json['availableAmount']),
      budgetRemainingPercent: asDoubleOrNull(json['budgetRemainingPercent']),
    );
  }
}

class CashflowSummary {
  const CashflowSummary({required this.income, required this.expense, required this.net});

  final double income;
  final double expense;
  final double net;

  factory CashflowSummary.fromJson(Map<String, dynamic> json) {
    return CashflowSummary(
      income: asDouble(json['income']),
      expense: asDouble(json['expense']),
      net: asDouble(json['net']),
    );
  }
}
