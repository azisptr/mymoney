import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/refresh_helper.dart';
import '../../../core/widgets/design_widgets.dart';
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/input_fields.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../transactions/presentation/widgets/transaction_draft_form.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/debt_models.dart';
import '../data/debt_repository.dart';
import 'whatsapp_reminder.dart';

class DebtsTab extends ConsumerStatefulWidget {
  const DebtsTab({super.key});

  @override
  ConsumerState<DebtsTab> createState() => _DebtsTabState();
}

class _DebtsTabState extends ConsumerState<DebtsTab> {
  DebtType? _filter;

  @override
  Widget build(BuildContext context) {
    final debts = ref.watch(debtsProvider);

    return Stack(
      children: [
        AsyncValueView<DebtsResponse>(
          value: debts,
          onRetry: () => ref.invalidate(debtsProvider),
          data: (data) {
            final items = data.items.where((d) => _filter == null || d.type == _filter).toList();
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(debtsProvider);
                await ref.read(debtsProvider.future);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 130),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          icon: Icons.arrow_upward_rounded,
                          color: AppColors.emeraldLight,
                          label: 'Total Piutang',
                          value: CurrencyFormatter.format(data.totalReceivable),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: StatTile(
                          icon: Icons.arrow_downward_rounded,
                          color: AppColors.coralSoft,
                          label: 'Total Utang',
                          value: CurrencyFormatter.format(data.totalDebt),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        FilterPill(
                          label: 'Semua',
                          selected: _filter == null,
                          onTap: () => setState(() => _filter = null),
                        ),
                        for (final type in DebtType.values)
                          FilterPill(
                            label: type.label,
                            selected: _filter == type,
                            onTap: () => setState(() => _filter = type),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (items.isEmpty)
                    const SizedBox(
                      height: 280,
                      child: EmptyState(
                        icon: Icons.handshake_outlined,
                        title: 'Belum ada catatan',
                        message: 'Catat utang atau piutang agar tidak ada yang terlupa.',
                      ),
                    )
                  else
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _DebtCard(debt: item),
                      ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DebtCard extends ConsumerWidget {
  const _DebtCard({required this.debt});

  final DebtItem debt;

  Color get _color => debt.type == DebtType.debt ? AppColors.expense : AppColors.income;

  Future<void> _remind(BuildContext context, WidgetRef ref) async {
    final sender = ref.read(authControllerProvider).valueOrNull?.fullName;
    final ok = await sendWhatsAppReminder(debt, senderName: sender);
    if (!ok && context.mounted) {
      showSnack(context, 'Tidak dapat membuka WhatsApp. Periksa nomor kontak atau pasang WhatsApp.', error: true);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus catatan?'),
        content: Text('Catatan ${debt.type.label.toLowerCase()} dengan ${debt.personName} akan dihapus. '
            'Saldo dompet yang sudah berubah karena cicilan tidak dikembalikan.'),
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
      await ref.read(debtRepositoryProvider).delete(debt.id);
      ref.invalidate(debtsProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, ApiException.messageOf(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPaid = debt.status == DebtStatus.paid;
    final canRemind = debt.type == DebtType.receivable &&
        !isPaid &&
        normalizeIndonesianPhone(debt.personPhone) != null;
    final percent = (debt.progress * 100).round();
    final initials = _initials(debt.personName);
    final badgeColor = debt.type == DebtType.debt ? AppColors.coralSoft : AppColors.emeraldLight;
    final badgeText = '${debt.type.label}'
        '${debt.dueDate != null ? ' • Jatuh tempo ${DateFormatter.dateOnly(debt.dueDate!)}' : ' • ${debt.status.label}'}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D3B51)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF4F46E5), AppColors.border],
                  ),
                ),
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.indigoPale,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debt.personName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TintBadge(text: badgeText, color: badgeColor, fontSize: 10),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_horiz_rounded, color: AppColors.textMuted),
                color: AppColors.surface,
                onSelected: (value) {
                  if (value == 'delete') _delete(context, ref);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem<String>(value: 'delete', child: Text('Hapus catatan')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Terbayar ${CurrencyFormatter.format(debt.paidAmount)} / ${CurrencyFormatter.format(debt.totalAmount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFCBD5E1)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SlimProgress(
            value: debt.progress,
            height: 5,
            track: AppColors.background,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                debt.type == DebtType.debt ? 'Sisa utang' : 'Sisa piutang',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
              Text(
                CurrencyFormatter.format(debt.remainingAmount),
                style: AppTheme.money(
                  size: 14,
                  weight: FontWeight.w800,
                  color: isPaid ? AppColors.textSecondary : const Color(0xFFF8FAFC),
                ),
              ),
            ],
          ),
          if (debt.note != null && debt.note!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(debt.note!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
          if (!isPaid) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.cardBorder)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: canRemind ? 10 : 1,
                    child: _CardAction(
                      icon: Icons.add_rounded,
                      label: debt.type == DebtType.debt ? 'Bayar Cicilan' : 'Catat Cicilan',
                      color: const Color(0xFFCBD5E1),
                      borderColor: const Color(0xFF3B4A60),
                      onTap: () => showAppSheet<void>(
                        context,
                        builder: (_) => _PaymentSheet(debt: debt),
                      ),
                    ),
                  ),
                  if (canRemind) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 14,
                      child: _CardAction(
                        icon: Icons.chat_outlined,
                        label: 'Ingatkan via WhatsApp',
                        color: AppColors.emeraldLight,
                        borderColor: AppColors.income.withValues(alpha: 0.38),
                        onTap: () => _remind(context, ref),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: borderColor),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentSheet extends ConsumerStatefulWidget {
  const _PaymentSheet({required this.debt});

  final DebtItem debt;

  @override
  ConsumerState<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<_PaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _walletId;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount.text = CurrencyFormatter.plain(widget.debt.remainingAmount);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit(String walletId) async {
    if (!_formKey.currentState!.validate()) return;
    final amount = CurrencyFormatter.parse(_amount.text);
    if (amount > widget.debt.remainingAmount) {
      setState(() => _error = 'Nominal melebihi sisa ${CurrencyFormatter.format(widget.debt.remainingAmount)}');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(debtRepositoryProvider).addPayment(
            debtId: widget.debt.id,
            walletId: walletId,
            amount: amount,
            note: _note.text,
          );
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Cicilan dicatat')));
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
    final isDebt = widget.debt.type == DebtType.debt;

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
                  title: isDebt ? 'Bayar Cicilan' : 'Terima Cicilan',
                  subtitle: '${widget.debt.personName} • sisa ${CurrencyFormatter.format(widget.debt.remainingAmount)}',
                ),
                AmountField(controller: _amount, label: 'Nominal cicilan'),
                const SizedBox(height: 14),
                PickerField<String>(
                  label: isDebt ? 'Bayar dari dompet' : 'Masuk ke dompet',
                  options: walletPickerOptions(wallets),
                  value: _walletId ?? wallets.first.id,
                  onChanged: (value) => setState(() => _walletId = value),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _note,
                  decoration: appInputDecoration('Catatan (opsional)'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: AppColors.expense)),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Simpan Cicilan',
                  loading: _loading,
                  onPressed: () => _submit(_walletId ?? wallets.first.id),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DebtFormSheet extends ConsumerStatefulWidget {
  const _DebtFormSheet();

  @override
  ConsumerState<_DebtFormSheet> createState() => _DebtFormSheetState();
}

class _DebtFormSheetState extends ConsumerState<_DebtFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DebtType _type = DebtType.debt;
  DateTime? _dueDate;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(debtRepositoryProvider).create(
            personName: _name.text.trim(),
            personPhone: _phone.text,
            type: _type,
            totalAmount: CurrencyFormatter.parse(_amount.text),
            dueDate: _dueDate,
            note: _note.text,
          );
      ref.invalidate(debtsProvider);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Catatan ditambahkan')));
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
            const SheetHeader(title: 'Catatan Utang / Piutang'),
            SegmentedButton<DebtType>(
              segments: const [
                ButtonSegment(value: DebtType.debt, label: Text('Utang saya')),
                ButtonSegment(value: DebtType.receivable, label: Text('Piutang')),
              ],
              selected: {_type},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: appInputDecoration('Nama orang'),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: appInputDecoration('No. WhatsApp (opsional)', hint: '0812xxxxxxx'),
            ),
            const SizedBox(height: 14),
            AmountField(controller: _amount, label: 'Jumlah'),
            const SizedBox(height: 14),
            DateField(
              label: 'Jatuh tempo (opsional)',
              value: _dueDate,
              allowClear: true,
              firstDate: DateTime.now().subtract(const Duration(days: 365)),
              lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
              onChanged: (value) => setState(() => _dueDate = value),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _note,
              maxLines: 2,
              decoration: appInputDecoration('Catatan (opsional)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.expense)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(label: 'Simpan', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

/// Buka formulir tambah (dipanggil dari tombol + di header layar Anggaran).
Future<void> showDebtFormSheet(BuildContext context) {
  return showAppSheet<void>(context, builder: (_) => const _DebtFormSheet());
}
