import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/form_helpers.dart';
import '../../../../core/widgets/input_fields.dart';
import '../../../../core/widgets/picker_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../categories/data/category_models.dart';
import '../../../categories/data/category_repository.dart';
import '../../../wallets/data/wallet_models.dart';
import '../../../wallets/data/wallet_repository.dart';
import '../../data/transaction_models.dart';

/// Opsi dompet untuk PickerField (dipakai juga oleh tab Transfer & dialog lain).
List<PickerOption<String>> walletPickerOptions(List<Wallet> wallets) {
  return [
    for (final w in wallets)
      PickerOption<String>(
        value: w.id,
        label: w.name,
        subtitle: CurrencyFormatter.format(w.balance),
        icon: IconMapper.byName(w.icon, fallback: IconMapper.walletTypeIcon(w.type.api)),
        color: AppColors.fromHex(w.colorHex, fallback: AppColors.primary),
      ),
  ];
}

/// Formulir INCOME/EXPENSE yang dipakai tab Manual, pratinjau hasil AI/Scan, dan edit transaksi.
class TransactionDraftForm extends ConsumerStatefulWidget {
  const TransactionDraftForm({
    super.key,
    this.initial,
    required this.submitLabel,
    required this.onSubmit,
    this.isAiGenerated = false,
    this.attachmentUrl,
  });

  final TransactionDraft? initial;
  final String submitLabel;
  final bool isAiGenerated;
  final String? attachmentUrl;
  final Future<void> Function(TransactionDraft draft) onSubmit;

  @override
  ConsumerState<TransactionDraftForm> createState() => _TransactionDraftFormState();
}

class _TransactionDraftFormState extends ConsumerState<TransactionDraftForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late TransactionType _type;
  String? _walletId;
  String? _categoryId;
  late DateTime _date;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _type = (initial?.type == TransactionType.income)
        ? TransactionType.income
        : TransactionType.expense;
    _amount = TextEditingController(
      text: (initial != null && initial.amount > 0) ? CurrencyFormatter.plain(initial.amount) : '',
    );
    _note = TextEditingController(text: initial?.note ?? '');
    // walletId kosong = belum ada saran dompet; pakai dompet pertama saat render.
    _walletId = (initial == null || initial.walletId.isEmpty) ? null : initial.walletId;
    _categoryId = initial?.categoryId;
    _date = (initial?.date ?? DateTime.now()).toLocal();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _pickDate(DateTime? picked) {
    if (picked == null) return;
    final now = DateTime.now();
    final sameDay = picked.year == _date.year && picked.month == _date.month && picked.day == _date.day;
    setState(() {
      _date = sameDay
          ? _date
          : DateTime(picked.year, picked.month, picked.day, now.hour, now.minute);
    });
  }

  Future<void> _submit(List<Wallet> wallets) async {
    if (!_formKey.currentState!.validate()) return;
    final walletId = _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    if (walletId == null) {
      setState(() => _error = 'Belum ada dompet. Tambahkan dompet terlebih dahulu.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        TransactionDraft(
          type: _type,
          amount: CurrencyFormatter.parse(_amount.text),
          walletId: walletId,
          categoryId: _categoryId,
          date: _date,
          note: _note.text,
          attachmentUrl: widget.attachmentUrl ?? widget.initial?.attachmentUrl,
          isAiGenerated: widget.isAiGenerated,
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.messageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    if (walletsAsync.isLoading || categoriesAsync.isLoading) {
      return const SizedBox(height: 160, child: LoadingView());
    }
    if (walletsAsync.hasError || categoriesAsync.hasError) {
      return ErrorView(
        message: ApiException.messageOf((walletsAsync.error ?? categoriesAsync.error)!),
        onRetry: () {
          ref.invalidate(walletsProvider);
          ref.invalidate(categoriesProvider);
        },
      );
    }

    final wallets = walletsAsync.requireValue.wallets;
    final categories = categoriesAsync.requireValue;
    final typeApi = _type.api;
    final visibleCategories = categories.where((c) => c.type == typeApi).toList();
    final effectiveWalletId = _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final effectiveCategoryId =
        visibleCategories.any((c) => c.id == _categoryId) ? _categoryId : null;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<TransactionType>(
            segments: const [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text('Pengeluaran'),
                icon: Icon(Icons.arrow_upward_rounded),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text('Pemasukan'),
                icon: Icon(Icons.arrow_downward_rounded),
              ),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: (selection) {
              setState(() {
                _type = selection.first;
                _categoryId = null;
              });
            },
          ),
          const SizedBox(height: 16),
          AmountField(controller: _amount),
          const SizedBox(height: 14),
          PickerField<String>(
            label: 'Dompet',
            options: walletPickerOptions(wallets),
            value: effectiveWalletId,
            onChanged: (value) => setState(() => _walletId = value),
          ),
          const SizedBox(height: 14),
          PickerField<String>(
            label: 'Kategori',
            placeholder: 'Tanpa kategori',
            allowClear: true,
            clearLabel: 'Tanpa kategori',
            options: [
              for (final Category c in visibleCategories)
                PickerOption<String>(
                  value: c.id,
                  label: c.name,
                  icon: IconMapper.byName(c.icon),
                  color: AppColors.fromHex(c.colorHex),
                ),
            ],
            value: effectiveCategoryId,
            onChanged: (value) => setState(() => _categoryId = value),
          ),
          const SizedBox(height: 14),
          DateField(
            label: 'Tanggal',
            value: _date,
            lastDate: DateTime.now().add(const Duration(days: 1)),
            onChanged: _pickDate,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _note,
            maxLines: 2,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: appInputDecoration('Catatan / merchant (opsional)'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(_error!, style: const TextStyle(color: AppColors.expense)),
          ],
          const SizedBox(height: 12),
          PrimaryButton(
            label: widget.submitLabel,
            loading: _loading,
            icon: Icons.check_rounded,
            onPressed: () => _submit(wallets),
          ),
        ],
      ),
    );
  }
}

/// Ubah hasil ekstraksi AI menjadi draft awal formulir.
TransactionDraft draftFromParsed(ParsedTransaction parsed, String fallbackWalletId) {
  return TransactionDraft(
    type: parsed.type,
    amount: parsed.amount,
    walletId: parsed.suggestedWalletId ?? fallbackWalletId,
    categoryId: parsed.suggestedCategoryId,
    date: parsed.transactionDate.toLocal(),
    note: parsed.merchantOrNote,
    attachmentUrl: parsed.attachmentUrl,
    isAiGenerated: true,
  );
}

/// Draft awal dari transaksi yang sudah ada (mode edit).
TransactionDraft draftFromItem(TransactionItem item) {
  return TransactionDraft(
    type: item.type,
    amount: item.amount,
    walletId: item.walletId,
    targetWalletId: item.targetWalletId,
    categoryId: item.categoryId,
    date: item.transactionDate.toLocal(),
    note: item.note ?? '',
    attachmentUrl: item.attachmentUrl,
    isAiGenerated: item.isAiGenerated,
  );
}
