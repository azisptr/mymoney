import '../../../core/utils/json_utils.dart';

/// Cerminan `SavingGoal` + field turunan dari backend (`withProgress`).
class SavingGoal {
  const SavingGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.deadline,
    required this.icon,
    required this.progressPercent,
    required this.remainingAmount,
    required this.isAchieved,
  });

  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final DateTime? deadline;
  final String? icon;
  final double progressPercent;
  final double remainingAmount;
  final bool isAchieved;

  factory SavingGoal.fromJson(Map<String, dynamic> json) {
    return SavingGoal(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      targetAmount: asDouble(json['targetAmount']),
      currentAmount: asDouble(json['currentAmount']),
      deadline: asDateOrNull(json['deadline']),
      icon: json['icon'] as String?,
      progressPercent: asDouble(json['progressPercent']),
      remainingAmount: asDouble(json['remainingAmount']),
      isAchieved: json['isAchieved'] as bool? ?? false,
    );
  }
}
