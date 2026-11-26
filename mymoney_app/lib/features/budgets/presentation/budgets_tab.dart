import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/utils/refresh_helper.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/design_widgets.dart';
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/input_fields.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../categories/data/category_repository.dart';
import '../data/budget_models.dart';
import '../data/budget_repository.dart';

Color budgetStatusColor(BudgetStatus status) {
  switch (status) {
    case BudgetStatus.safe:
      return AppColors.income;
    case BudgetStatus.warning:
      return AppColors.warning;
    case BudgetStatus.exceeded:
      return AppColors.expense;
  }
}

String budgetStatusLabel(BudgetStatus status) {
  switch (status) {
    case BudgetStatus.safe:
      return 'Aman';
    case BudgetStatus.warning:
      return 'Hampir habis';
    case BudgetStatus.exceeded:
      return 'Melebihi batas';
  }
}

class BudgetsTab extends ConsumerWidget {
  const BudgetsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(budgetProgressProvider);

    return Stack(
      children: [
        AsyncValueView<BudgetProgress>(
          value: progress,
          onRetry: () => ref.invalidate(budgetProgressProvider),
          data: (data) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(budgetProgressProvider);
              await ref.read(budgetProgressProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 130),
              children: [
                _SummaryCard(data: data),
                const SizedBox(height: 16),
                if (data.items.isEmpty)
                  const SizedBox(
                    height: 260,
                    child: EmptyState(
                      icon: Icons.pie_chart_outline,
                      title: 'Belum ada anggaran',
                      message:
                          'Tetapkan batas pengeluaran per kategori agar Safe-to-Spend lebih akurat.',
                    ),
                  )
                else
                  for (final item in data.items) ...[
                    _BudgetTile(item: item),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final BudgetProgress data;

  @override
  Widget build(BuildContext context) {
    final summary = data.summary;
    final color = budgetStatusColor(summary.status);
    final monthLabel = DateFormatter.monthYear(DateTime(data.year, data.month));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.34)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.64],
          colors: [AppColors.primary.withValues(alpha: 0.13), AppColors.cardSurface],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ANGGARAN ${monthLabel.toUpperCase()}',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: AppColors.indigoLight,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CurrencyFormatter.format(summary.totalSpent),
                    style: AppTheme.money(size: 24, weight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'dari ${CurrencyFormatter.format(summary.totalLimit)}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SlimProgress(
            value: summary.percentUsed / 100,
            color: color,
            height: 7,
            track: AppColors.background,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${summary.percentUsed.toStringAsFixed(0)}% terpakai',
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
              ),
              Text(
                summary.remaining >= 0
                    ? 'Sisa ${CurrencyFormatter.format(summary.remaining)}'
                    : 'Lebih ${CurrencyFormatter.format(summary.remaining.abs())}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetTile extends ConsumerWidget {
  const _BudgetTile({required this.item});

  final BudgetItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = budgetStatusColor(item.status);
    final category = item.category;
    final categoryColor = AppColors.fromHex(category?.colorHex);

    return AppCard(
      onTap: () => showBudgetSheet(context, existing: item),
      padding: const EdgeInsets.all(14),
      borderColor: AppColors.border,
      child: Column(
        children: [
          Row(
            children: [
              ToneIcon(icon: IconMapper.byName(category?.icon), color: categoryColor, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ANGGARAN BULANAN',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category?.name ?? 'Kategori',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Text(
                '${item.percentUsed.toStringAsFixed(0)}%',
                style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SlimProgress(
            value: item.percentUsed / 100,
            color: color,
            height: 6,
            track: AppColors.background,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${CurrencyFormatter.format(item.spent)} terpakai',
                style: TextStyle(color: color, fontSize: 11.5),
              ),
              Text(
                item.remaining >= 0
                    ? 'dari ${CurrencyFormatter.format(item.amountLimit)}'
                    : 'Lebih ${CurrencyFormatter.format(item.remaining.abs())}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Sheet atur anggaran. [existing] != null berarti ubah batas kategori itu (atau hapus).
Future<void> showBudgetSheet(BuildContext context, {BudgetItem? existing}) {
  return showAppSheet<void>(context, builder: (_) => _BudgetSheet(existing: existing));
}

class _BudgetSheet extends ConsumerStatefulWidget {
  const _BudgetSheet({this.existing});

  final BudgetItem? existing;

  @override
  ConsumerState<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends ConsumerState<_BudgetSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  String? _categoryId;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _categoryId = existing?.categoryId;
    _amount = TextEditingController(
      text: existing == null ? '' : CurrencyFormatter.plain(existing.amountLimit),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final categoryId = _categoryId;
    if (categoryId == null) {
      setState(() => _error = 'Pilih kategori pengeluaran.');
      return;
    }
    await _run(() async {
      await ref.read(budgetRepositoryProvider).upsert(
            categoryId: categoryId,
            amountLimit: CurrencyFormatter.parse(_amount.text),
          );
      return 'Anggaran disimpan';
    });
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    await _run(() async {
      await ref.read(budgetRepositoryProvider).delete(existing.id);
      return 'Anggaran dihapus';
    });
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final message = await action();
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = ApiException.messageOf(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final isEdit = widget.existing != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeader(
              title: isEdit ? 'Ubah Anggaran' : 'Atur Anggaran',
              subtitle: 'Batas pengeluaran untuk bulan berjalan',
            ),
            categoriesAsync.when(
              loading: () => const SizedBox(height: 60, child: LoadingView()),
              error: (e, _) => ErrorView(
                message: ApiException.messageOf(e),
                onRetry: () => ref.invalidate(categoriesProvider),
              ),
              data: (categories) => PickerField<String>(
                label: 'Kategori pengeluaran',
                value: _categoryId,
                options: [
                  for (final c in categories.where((c) => c.isExpense))
                    PickerOption<String>(
                      value: c.id,
                      label: c.name,
                      icon: IconMapper.byName(c.icon),
                      color: AppColors.fromHex(c.colorHex),
                    ),
                ],
                // Kategori tidak bisa diganti saat mengubah (ubah = nominal batasnya).
                onChanged: (value) {
                  if (!isEdit) setState(() => _categoryId = value);
                },
              ),
            ),
            const SizedBox(height: 14),
            AmountField(controller: _amount, label: 'Batas anggaran'),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.expense)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(label: 'Simpan Anggaran', loading: _loading, onPressed: _save),
            if (isEdit) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _loading ? null : _delete,
                icon: const Icon(Icons.delete_outline, color: AppColors.expense),
                label: const Text('Hapus anggaran', style: TextStyle(color: AppColors.expense)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
