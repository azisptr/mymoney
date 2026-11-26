import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/refresh_helper.dart';
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/input_fields.dart';
import '../../../core/widgets/picker_field.dart';
import '../data/wallet_models.dart';
import '../data/wallet_repository.dart';

Future<void> showAddWalletSheet(BuildContext context) {
  return showAppSheet<void>(context, builder: (_) => const _AddWalletSheet());
}

Future<void> showWalletDetailSheet(BuildContext context, Wallet wallet) {
  return showAppSheet<void>(context, builder: (_) => _WalletDetailSheet(wallet: wallet));
}

class _AddWalletSheet extends ConsumerStatefulWidget {
  const _AddWalletSheet();

  @override
  ConsumerState<_AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends ConsumerState<_AddWalletSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _balance = TextEditingController();
  WalletType _type = WalletType.bank;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(walletRepositoryProvider).create(
            name: _name.text.trim(),
            type: _type,
            balance: CurrencyFormatter.parse(_balance.text),
          );
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Dompet ditambahkan')));
      }
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.messageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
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
            const SheetHeader(title: 'Tambah Dompet'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: appInputDecoration('Nama dompet', hint: 'Mis. BCA, GoPay'),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            PickerField<WalletType>(
              label: 'Jenis dompet',
              value: _type,
              options: [
                for (final type in WalletType.values)
                  PickerOption<WalletType>(
                    value: type,
                    label: type.label,
                    icon: IconMapperAccess.walletIcon(type),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _type = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _balance,
              keyboardType: TextInputType.number,
              inputFormatters: [RupiahInputFormatter()],
              decoration: appInputDecoration('Saldo awal (opsional)', prefixText: 'Rp '),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.expense)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(label: 'Simpan Dompet', loading: _loading, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

class _WalletDetailSheet extends ConsumerStatefulWidget {
  const _WalletDetailSheet({required this.wallet});

  final Wallet wallet;

  @override
  ConsumerState<_WalletDetailSheet> createState() => _WalletDetailSheetState();
}

class _WalletDetailSheetState extends ConsumerState<_WalletDetailSheet> {
  late final TextEditingController _name;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.wallet.name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _rename() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama tidak boleh kosong');
      return;
    }
    await _run(() async {
      await ref.read(walletRepositoryProvider).update(widget.wallet.id, name: name);
      return 'Nama dompet diperbarui';
    });
  }

  Future<void> _delete() async {
    await _run(() async {
      await ref.read(walletRepositoryProvider).delete(widget.wallet.id);
      return 'Dompet dihapus';
    });
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _busy = true;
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
          _busy = false;
          _error = ApiException.messageOf(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = widget.wallet;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(title: wallet.name, subtitle: wallet.type.label),
          Center(
            child: Text(
              CurrencyFormatter.format(wallet.balance),
              style: AppTheme.money(size: 28, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 20),
          TextField(controller: _name, decoration: appInputDecoration('Nama dompet')),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: AppColors.expense)),
          ],
          const SizedBox(height: 16),
          PrimaryButton(label: 'Simpan Nama', loading: _busy, onPressed: _rename),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _busy ? null : _delete,
            icon: const Icon(Icons.delete_outline, color: AppColors.expense),
            label: const Text(
              'Hapus dompet (hanya jika kosong)',
              style: TextStyle(color: AppColors.expense),
            ),
          ),
        ],
      ),
    );
  }
}

/// Akses ikon jenis dompet tanpa mengimpor IconMapper di setiap pemanggil.
class IconMapperAccess {
  IconMapperAccess._();

  static IconData walletIcon(WalletType type) {
    switch (type) {
      case WalletType.cash:
        return Icons.payments;
      case WalletType.bank:
        return Icons.account_balance;
      case WalletType.ewallet:
        return Icons.phone_android;
      case WalletType.investment:
        return Icons.trending_up;
    }
  }
}
