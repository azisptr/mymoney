import '../../../core/utils/json_utils.dart';
import '../../categories/data/category_models.dart';

/// Cerminan enum Prisma `BillingCycle`.
enum BillingCycle {
  weekly('WEEKLY', 'Mingguan'),
  monthly('MONTHLY', 'Bulanan'),
  yearly('YEARLY', 'Tahunan');

  const BillingCycle(this.api, this.label);
  final String api;
  final String label;

  static BillingCycle fromApi(String? value) {
    return BillingCycle.values.firstWhere(
      (c) => c.api == value,
      orElse: () => BillingCycle.monthly,
    );
  }
}

/// Cerminan `RecurringBill` + info jatuh tempo dari backend (`withDueInfo`).
class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.name,
    required this.amount,
    required this.cycle,
    required this.nextDueDate,
    required this.remindDaysBefore,
    required this.isActive,
    required this.walletId,
    required this.categoryId,
    required this.category,
    required this.walletName,
    required this.dueInDays,
    required this.isOverdue,
    required this.isReminderDue,
  });

  final String id;
  final String name;
  final double amount;
  final BillingCycle cycle;
  final DateTime nextDueDate;
  final int remindDaysBefore;
  final bool isActive;
  final String? walletId;
  final String? categoryId;
  final CategoryRef? category;
  final String? walletName;
  final int dueInDays;
  final bool isOverdue;
  final bool isReminderDue;

  factory RecurringBill.fromJson(Map<String, dynamic> json) {
    final wallet = json['wallet'];
    return RecurringBill(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      amount: asDouble(json['amount']),
      cycle: BillingCycle.fromApi(json['cycle'] as String?),
      nextDueDate: asDate(json['nextDueDate']),
      remindDaysBefore: asInt(json['remindDaysBefore']),
      isActive: json['isActive'] as bool? ?? true,
      walletId: json['walletId'] as String?,
      categoryId: json['categoryId'] as String?,
      category: CategoryRef.maybe(json['category']),
      walletName: wallet == null ? null : asMap(wallet)['name'] as String?,
      dueInDays: asInt(json['dueInDays']),
      isOverdue: json['isOverdue'] as bool? ?? false,
      isReminderDue: json['isReminderDue'] as bool? ?? false,
    );
  }
}
