import '../../../core/utils/json_utils.dart';

/// Cerminan enum Prisma `DebtType`.
enum DebtType {
  debt('DEBT', 'Utang'),
  receivable('RECEIVABLE', 'Piutang');

  const DebtType(this.api, this.label);
  final String api;
  final String label;

  static DebtType fromApi(String? value) {
    return DebtType.values.firstWhere(
      (t) => t.api == value,
      orElse: () => DebtType.debt,
    );
  }
}

/// Cerminan enum Prisma `DebtStatus`.
enum DebtStatus {
  open('OPEN', 'Belum dibayar'),
  partial('PARTIAL', 'Dicicil'),
  paid('PAID', 'Lunas');

  const DebtStatus(this.api, this.label);
  final String api;
  final String label;

  static DebtStatus fromApi(String? value) {
    return DebtStatus.values.firstWhere(
      (s) => s.api == value,
      orElse: () => DebtStatus.open,
    );
  }
}

/// Cerminan `DebtReceivable` + `remainingAmount` dari backend.
class DebtItem {
  const DebtItem({
    required this.id,
    required this.personName,
    required this.personPhone,
    required this.type,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.dueDate,
    required this.status,
    required this.note,
  });

  final String id;
  final String personName;
  final String? personPhone;
  final DebtType type;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final DateTime? dueDate;
  final DebtStatus status;
  final String? note;

  double get progress => totalAmount <= 0 ? 0 : (paidAmount / totalAmount).clamp(0.0, 1.0);

  factory DebtItem.fromJson(Map<String, dynamic> json) {
    return DebtItem(
      id: json['id'] as String,
      personName: json['personName'] as String? ?? '',
      personPhone: json['personPhone'] as String?,
      type: DebtType.fromApi(json['type'] as String?),
      totalAmount: asDouble(json['totalAmount']),
      paidAmount: asDouble(json['paidAmount']),
      remainingAmount: asDouble(json['remainingAmount']),
      dueDate: asDateOrNull(json['dueDate']),
      status: DebtStatus.fromApi(json['status'] as String?),
      note: json['note'] as String?,
    );
  }
}

class DebtsResponse {
  const DebtsResponse({
    required this.totalDebt,
    required this.totalReceivable,
    required this.items,
  });

  final double totalDebt;
  final double totalReceivable;
  final List<DebtItem> items;

  factory DebtsResponse.fromJson(Map<String, dynamic> json) {
    final summary = asMap(json['summary']);
    return DebtsResponse(
      totalDebt: asDouble(summary['totalDebt']),
      totalReceivable: asDouble(summary['totalReceivable']),
      items: asMapList(json['items']).map(DebtItem.fromJson).toList(),
    );
  }
}
