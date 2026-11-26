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
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/input_fields.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../transactions/presentation/widgets/transaction_draft_form.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/goal_models.dart';
import '../data/goal_repository.dart';

const List<String> _goalIcons = [
  'savings',
  'flight',
  'laptop',
  'phone_android',
  'two_wheeler',
  'home',
  'school',
  'beach_access',
  'celebration',
  'flag',
];

class GoalsTab extends ConsumerWidget {
  const GoalsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider);

    return Stack(
      children: [
        AsyncValueView<List<SavingGoal>>(
          value: goals,
          onRetry: () => ref.invalidate(goalsProvider),
          data: (items) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(goalsProvider);
              await ref.read(goalsProvider.future);
            },
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(
                        height: 360,
                        child: EmptyState(
                          icon: Icons.savings_outlined,
                          title: 'Belum ada target tabungan',
                          message: 'Buat target, mis. Dana Darurat atau Liburan, lalu alokasikan dana dari dompet.',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 130),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, index) => _GoalCard(goal: items[index]),
                  ),
          ),
        ),
      ],
    );
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});

  final SavingGoal goal;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (goal.currentAmount > 0) {
      await showAppSheet<void>(context, builder: (_) => _RefundDeleteSheet(goal: goal));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus target?'),
        content: Text('Target "${goal.name}" akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus', style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(goalRepositoryProvider).delete(goal.id);
      refreshFinanceData(ref);
    } catch (e) {
      if (context.mounted) showSnack(context, ApiException.messageOf(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = (goal.progressPercent / 100).clamp(0.0, 1.0);
    final color = goal.isAchieved ? AppColors.income : AppColors.primary;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(IconMapper.byName(goal.icon, fallback: Icons.savings), color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    if (goal.deadline != null)
                      Text(
                        'Tenggat ${DateFormatter.dateOnly(goal.deadline!)}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                color: AppColors.surface,
                onSelected: (value) {
                  if (value == 'delete') _delete(context, ref);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem<String>(value: 'delete', child: Text('Hapus target')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(goal.currentAmount),
                style: AppTheme.money(size: 20, weight: FontWeight.w800),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  'dari ${CurrencyFormatter.format(goal.targetAmount)}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                goal.isAchieved
                    ? 'Target tercapai 🎉'
                    : '${goal.progressPercent.toStringAsFixed(0)}% • kurang ${CurrencyFormatter.format(goal.remainingAmount)}',
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
              ),
              TextButton.icon(
                onPressed: () => showAppSheet<void>(
                  context,
                  builder: (_) => _AllocateSheet(goal: goal),
                ),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('Alokasi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalFormSheet extends ConsumerStatefulWidget {
  const _GoalFormSheet();

  @override
  ConsumerState<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends ConsumerState<_GoalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _target = TextEditingController();
  DateTime? _deadline;
  String _icon = 'savings';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(goalRepositoryProvider).create(
            name: _name.text.trim(),
            targetAmount: CurrencyFormatter.parse(_target.text),
            deadline: _deadline,
            icon: _icon,
          );
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Target tabungan dibuat')));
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHeader(title: 'Target Tabungan Baru'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: appInputDecoration('Nama target', hint: 'Mis. Dana darurat'),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            AmountField(controller: _target, label: 'Nominal target'),
            const SizedBox(height: 14),
            DateField(
              label: 'Tenggat (opsional)',
              value: _deadline,
              allowClear: true,
              firstDate: DateTime.now(),
              onChanged: (value) => setState(() => _deadline = value),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in _goalIcons)
                  ChoiceChip(
                    label: Icon(IconMapper.byName(name), size: 20),
                    selected: _icon == name,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.background,
                    side: const BorderSide(color: AppColors.border),
                    onSelected: (_) => setState(() => _icon = name),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.expense)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(label: 'Buat Target', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

class _AllocateSheet extends ConsumerStatefulWidget {
  const _AllocateSheet({required this.goal});

  final SavingGoal goal;

  @override
  ConsumerState<_AllocateSheet> createState() => _AllocateSheetState();
}

class _AllocateSheetState extends ConsumerState<_AllocateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  String? _walletId;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit(String fallbackWalletId) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(goalRepositoryProvider).allocate(
            goalId: widget.goal.id,
            walletId: _walletId ?? fallbackWalletId,
            amount: CurrencyFormatter.parse(_amount.text),
          );
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Dana dialokasikan')));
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
    final walletsAsync = ref.watch(walletsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: AsyncValueView(
        value: walletsAsync,
        onRetry: () => ref.invalidate(walletsProvider),
        data: (data) {
          final wallets = data.wallets;
          if (wallets.isEmpty) {
            return const EmptyState(icon: Icons.account_balance_wallet_outlined, title: 'Belum ada dompet');
          }
          return Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetHeader(
                  title: 'Alokasi ke ${widget.goal.name}',
                  subtitle: 'Dana dipindahkan dari dompet ke target tabungan.',
                ),
                PickerField<String>(
                  label: 'Ambil dari dompet',
                  options: walletPickerOptions(wallets),
                  value: _walletId ?? wallets.first.id,
                  onChanged: (value) => setState(() => _walletId = value),
                ),
                const SizedBox(height: 14),
                AmountField(controller: _amount, label: 'Nominal alokasi'),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: AppColors.expense)),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Alokasikan Dana',
                  loading: _loading,
                  onPressed: () => _submit(wallets.first.id),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Hapus target yang masih berisi dana: dana wajib dikembalikan ke salah satu dompet.
class _RefundDeleteSheet extends ConsumerStatefulWidget {
  const _RefundDeleteSheet({required this.goal});

  final SavingGoal goal;

  @override
  ConsumerState<_RefundDeleteSheet> createState() => _RefundDeleteSheetState();
}

class _RefundDeleteSheetState extends ConsumerState<_RefundDeleteSheet> {
  String? _walletId;
  bool _loading = false;
  String? _error;

  Future<void> _submit(String fallbackWalletId) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(goalRepositoryProvider).delete(
            widget.goal.id,
            refundWalletId: _walletId ?? fallbackWalletId,
          );
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Target dihapus, dana dikembalikan')));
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
    final walletsAsync = ref.watch(walletsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: AsyncValueView(
        value: walletsAsync,
        onRetry: () => ref.invalidate(walletsProvider),
        data: (data) {
          final wallets = data.wallets;
          if (wallets.isEmpty) {
            return const EmptyState(icon: Icons.account_balance_wallet_outlined, title: 'Belum ada dompet');
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetHeader(
                title: 'Hapus ${widget.goal.name}',
                subtitle:
                    'Dana ${CurrencyFormatter.format(widget.goal.currentAmount)} akan dikembalikan ke dompet pilihanmu.',
              ),
              PickerField<String>(
                label: 'Kembalikan ke dompet',
                options: walletPickerOptions(wallets),
                value: _walletId ?? wallets.first.id,
                onChanged: (value) => setState(() => _walletId = value),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: AppColors.expense)),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Kembalikan Dana & Hapus',
                color: AppColors.expense,
                loading: _loading,
                onPressed: () => _submit(wallets.first.id),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Buka formulir tambah (dipanggil dari tombol + di header layar Anggaran).
Future<void> showGoalFormSheet(BuildContext context) {
  return showAppSheet<void>(context, builder: (_) => const _GoalFormSheet());
}
