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
import '../../categories/data/category_repository.dart';
import '../../transactions/presentation/widgets/transaction_draft_form.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/bill_models.dart';
import '../data/bill_repository.dart';

class BillsTab extends ConsumerWidget {
  const BillsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bills = ref.watch(recurringBillsProvider);

    return Stack(
      children: [
        AsyncValueView<List<RecurringBill>>(
          value: bills,
          onRetry: () => ref.invalidate(recurringBillsProvider),
          data: (items) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(recurringBillsProvider);
              await ref.read(recurringBillsProvider.future);
            },
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(
                        height: 360,
                        child: EmptyState(
                          icon: Icons.event_repeat_outlined,
                          title: 'Belum ada tagihan rutin',
                          message: 'Catat langganan, listrik, atau cicilan agar jatuh temponya tidak terlewat.',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 130),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, index) => _BillCard(bill: items[index]),
                  ),
          ),
        ),
      ],
    );
  }
}

class _BillCard extends ConsumerWidget {
  const _BillCard({required this.bill});

  final RecurringBill bill;

  Color get _dueColor {
    if (bill.isOverdue) return AppColors.expense;
    if (bill.isReminderDue) return AppColors.warning;
    return AppColors.textSecondary;
  }

  String get _dueLabel {
    if (bill.isOverdue) return 'Terlambat ${bill.dueInDays.abs()} hari';
    if (bill.dueInDays == 0) return 'Jatuh tempo hari ini';
    return 'Jatuh tempo ${bill.dueInDays} hari lagi';
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus tagihan?'),
        content: Text('Tagihan "${bill.name}" akan dihapus.'),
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
      await ref.read(billRepositoryProvider).delete(bill.id);
      ref.invalidate(recurringBillsProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, ApiException.messageOf(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = bill.category;
    final color = cat == null ? AppColors.primary : AppColors.fromHex(cat.colorHex);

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
                child: Icon(
                  IconMapper.byName(cat?.icon, fallback: Icons.receipt_long),
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(bill.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      '${bill.cycle.label} • ${DateFormatter.dateOnly(bill.nextDueDate)}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.format(bill.amount),
                style: AppTheme.money(size: 15, color: AppColors.expense),
              ),
              PopupMenuButton<String>(
                color: AppColors.surface,
                onSelected: (value) {
                  if (value == 'delete') _delete(context, ref);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem<String>(value: 'delete', child: Text('Hapus tagihan')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _dueColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _dueLabel,
                  style: TextStyle(color: _dueColor, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => showAppSheet<void>(context, builder: (_) => _PaySheet(bill: bill)),
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Tandai Lunas'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaySheet extends ConsumerStatefulWidget {
  const _PaySheet({required this.bill});

  final RecurringBill bill;

  @override
  ConsumerState<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<_PaySheet> {
  String? _walletId;
  bool _loading = false;
  String? _error;

  Future<void> _submit(String walletId) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(billRepositoryProvider).pay(widget.bill.id, walletId: walletId);
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Tagihan dibayar & dicatat sebagai pengeluaran')));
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
          final preferred = widget.bill.walletId;
          final defaultId = (preferred != null && wallets.any((w) => w.id == preferred))
              ? preferred
              : wallets.first.id;
          final effective = _walletId ?? defaultId;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetHeader(
                title: 'Bayar ${widget.bill.name}',
                subtitle: '${CurrencyFormatter.format(widget.bill.amount)} akan dicatat sebagai pengeluaran.',
              ),
              PickerField<String>(
                label: 'Bayar dari dompet',
                options: walletPickerOptions(wallets),
                value: effective,
                onChanged: (value) => setState(() => _walletId = value),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: AppColors.expense)),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Konfirmasi Pembayaran',
                loading: _loading,
                onPressed: () => _submit(effective),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BillFormSheet extends ConsumerStatefulWidget {
  const _BillFormSheet();

  @override
  ConsumerState<_BillFormSheet> createState() => _BillFormSheetState();
}

class _BillFormSheetState extends ConsumerState<_BillFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _amount = TextEditingController();
  BillingCycle _cycle = BillingCycle.monthly;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  String? _categoryId;
  String? _walletId;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(billRepositoryProvider).create(
            name: _name.text.trim(),
            amount: CurrencyFormatter.parse(_amount.text),
            cycle: _cycle,
            nextDueDate: _dueDate,
            categoryId: _categoryId,
            walletId: _walletId,
          );
      ref.invalidate(recurringBillsProvider);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Tagihan rutin ditambahkan')));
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
    final wallets = ref.watch(walletsProvider).valueOrNull?.wallets ?? const [];
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? const [])
        .where((c) => c.type == 'EXPENSE')
        .toList();
    final walletValue = wallets.any((w) => w.id == _walletId) ? _walletId : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHeader(title: 'Tagihan Rutin Baru'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: appInputDecoration('Nama tagihan', hint: 'Mis. Listrik PLN'),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            AmountField(controller: _amount),
            const SizedBox(height: 14),
            PickerField<BillingCycle>(
              label: 'Siklus',
              options: [
                for (final c in BillingCycle.values)
                  PickerOption<BillingCycle>(value: c, label: c.label),
              ],
              value: _cycle,
              onChanged: (value) => setState(() => _cycle = value ?? BillingCycle.monthly),
            ),
            const SizedBox(height: 14),
            DateField(
              label: 'Jatuh tempo berikutnya',
              value: _dueDate,
              firstDate: DateTime.now().subtract(const Duration(days: 30)),
              lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
              onChanged: (value) => setState(() => _dueDate = value ?? _dueDate),
            ),
            const SizedBox(height: 14),
            PickerField<String>(
              label: 'Kategori (opsional)',
              placeholder: 'Tanpa kategori',
              allowClear: true,
              clearLabel: 'Tanpa kategori',
              options: [
                for (final c in categories)
                  PickerOption<String>(
                    value: c.id,
                    label: c.name,
                    icon: IconMapper.byName(c.icon),
                    color: AppColors.fromHex(c.colorHex),
                  ),
              ],
              value: _categoryId,
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: 14),
            PickerField<String>(
              label: 'Dompet pembayaran (opsional)',
              placeholder: 'Pilih saat membayar',
              allowClear: true,
              clearLabel: 'Pilih saat membayar',
              options: walletPickerOptions(wallets),
              value: walletValue,
              onChanged: (value) => setState(() => _walletId = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.expense)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(label: 'Simpan Tagihan', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

/// Buka formulir tambah (dipanggil dari tombol + di header layar Anggaran).
Future<void> showBillFormSheet(BuildContext context) {
  return showAppSheet<void>(context, builder: (_) => const _BillFormSheet());
}
