import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/bills/data/bill_repository.dart';
import '../../features/budgets/data/budget_repository.dart';
import '../../features/dashboard/data/dashboard_repository.dart';
import '../../features/debts/data/debt_repository.dart';
import '../../features/goals/data/goal_repository.dart';
import '../../features/intelligence/data/intelligence_repository.dart';
import '../../features/transactions/data/transaction_repository.dart';
import '../../features/wallets/data/wallet_repository.dart';

/// Muat ulang seluruh data keuangan setelah ada mutasi (transaksi, utang, cicilan, dll).
/// Satu mutasi bisa memengaruhi saldo dompet, Safe-to-Spend, anggaran, dan insight sekaligus.
void refreshFinanceData(WidgetRef ref) {
  ref.invalidate(dashboardProvider);
  ref.invalidate(walletsProvider);
  ref.invalidate(transactionsPagerProvider);
  ref.invalidate(budgetProgressProvider);
  ref.invalidate(goalsProvider);
  ref.invalidate(recurringBillsProvider);
  ref.invalidate(debtsProvider);
  ref.invalidate(insightsProvider);
}
