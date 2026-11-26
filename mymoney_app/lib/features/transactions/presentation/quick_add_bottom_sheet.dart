import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/image_compressor.dart';
import '../../../core/utils/refresh_helper.dart';
import '../../../core/widgets/design_widgets.dart';
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/input_fields.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../categories/data/category_repository.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';
import 'receipt_camera_screen.dart';
import 'widgets/transaction_draft_form.dart';

/// Buka modal "Tambah Transaksi" (4 tab): AI Cepat, Scan Struk, Manual, Transfer.
Future<void> showQuickAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.sheet,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      side: BorderSide(color: AppColors.sheetBorder),
    ),
    builder: (_) => const QuickAddBottomSheet(),
  );
}

/// Muat ulang data, tutup sheet, lalu tampilkan snackbar di scaffold induk.
void _finishAndClose(BuildContext context, WidgetRef ref, String message) {
  refreshFinanceData(ref);
  final messenger = ScaffoldMessenger.of(context);
  Navigator.of(context).pop();
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

class QuickAddBottomSheet extends StatefulWidget {
  const QuickAddBottomSheet({super.key, this.initialTab = 0});

  /// 0 AI Cepat, 1 Scan Struk, 2 Manual, 3 Transfer.
  final int initialTab;

  @override
  State<QuickAddBottomSheet> createState() => _QuickAddBottomSheetState();
}

class _QuickAddBottomSheetState extends State<QuickAddBottomSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _items = [
    SegmentedTabItem(Icons.auto_awesome, 'AI Cepat'),
    SegmentedTabItem(Icons.photo_camera_outlined, 'Scan Struk'),
    SegmentedTabItem(Icons.edit_outlined, 'Manual'),
    SegmentedTabItem(Icons.swap_horiz_rounded, 'Transfer'),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: FractionallySizedBox(
        heightFactor: 0.94,
        child: Column(
          children: [
            const SizedBox(height: 10),
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: SheetHeading(
                icon: Icons.receipt_long_outlined,
                title: 'Tambah Transaksi',
                subtitle: 'Pilih cara paling praktis untuk mencatat',
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 0),
              child: SegmentedTabs(controller: _tabs, items: _items),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  const _AiQuickTab(),
                  _ScanReceiptTab(onManual: () => _tabs.animateTo(2)),
                  const _ManualTab(),
                  const _TransferTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 1: AI Cepat (NLP)
// ---------------------------------------------------------------------------

class _AiQuickTab extends ConsumerStatefulWidget {
  const _AiQuickTab();

  @override
  ConsumerState<_AiQuickTab> createState() => _AiQuickTabState();
}

class _AiQuickTabState extends ConsumerState<_AiQuickTab> {
  static const _examples = [
    'Makan siang nasi padang 32rb pakai GoPay',
    'Bensin motor 50 ribu',
    'Terima gaji 5jt',
  ];

  final _text = TextEditingController();
  bool _loading = false;
  String? _error;
  ParsedTransaction? _parsed;
  Key _formKey = UniqueKey();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final input = _text.text.trim();
    if (input.isEmpty) {
      setState(() => _error = 'Tulis transaksinya dulu, mis. "Kopi 25rb".');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _parsed = null;
    });
    try {
      final parsed = await ref.read(transactionRepositoryProvider).aiParse(input);
      if (!mounted) return;
      setState(() {
        _parsed = parsed;
        _formKey = UniqueKey();
      });
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.messageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    final wallets = ref.watch(walletsProvider).valueOrNull?.wallets ?? const [];
    final fallbackWalletId = wallets.isNotEmpty ? wallets.first.id : '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 10, 10),
            decoration: BoxDecoration(
              color: AppColors.tabsBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary),
              boxShadow: [
                BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), spreadRadius: 3),
                BoxShadow(color: AppColors.primary.withValues(alpha: 0.12), blurRadius: 24),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _text,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 14.5, height: 1.5, color: Color(0xFFE2E8F0)),
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Makan siang nasi padang 32rb pakai GoPay',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.fromLTRB(0, 8, 0, 8),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: Colors.transparent,
                    child: Ink(
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _loading ? null : _analyze,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_loading)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              else
                                const Icon(Icons.auto_awesome, size: 16, color: Colors.white),
                              const SizedBox(width: 7),
                              const Text(
                                'Proses AI',
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final example in _examples)
                ActionChip(
                  label: Text(example, style: const TextStyle(fontSize: 12)),
                  backgroundColor: AppColors.tabsBg,
                  side: const BorderSide(color: AppColors.tabsBorder),
                  onPressed: () => setState(() => _text.text = example),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: AppColors.expense)),
          ],
          if (parsed != null) ...[
            const SizedBox(height: 20),
            const InfoBanner(text: 'Hasil Deteksi Otomatis. Periksa dan ubah bila perlu sebelum disimpan.'),
            const SizedBox(height: 14),
            TransactionDraftForm(
              key: _formKey,
              initial: draftFromParsed(parsed, fallbackWalletId),
              isAiGenerated: true,
              submitLabel: 'Simpan Transaksi',
              onSubmit: (draft) async {
                await ref.read(transactionRepositoryProvider).create(draft);
                if (context.mounted) _finishAndClose(context, ref, 'Transaksi tersimpan');
              },
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 2: Scan Struk (AI multimodal) — mengikuti desain "Receipt Scanner"
// ---------------------------------------------------------------------------

class _ScanReceiptTab extends ConsumerStatefulWidget {
  const _ScanReceiptTab({required this.onManual});

  final VoidCallback onManual;

  @override
  ConsumerState<_ScanReceiptTab> createState() => _ScanReceiptTabState();
}

class _ScanReceiptTabState extends ConsumerState<_ScanReceiptTab> {
  final ImagePicker _picker = ImagePicker();
  bool _loading = false;
  bool _saving = false;
  bool _editing = false;
  String _status = '';
  String? _error;
  Uint8List? _preview;
  ParsedTransaction? _parsed;
  Key _formKey = UniqueKey();

  Future<void> _openCamera() async {
    final result = await openReceiptCamera(context);
    if (!mounted || result == null) return;
    switch (result.action) {
      case ReceiptCameraAction.captured:
        final path = result.path;
        if (path != null) await _process(path);
      case ReceiptCameraAction.gallery:
        await _pickFromPicker(ImageSource.gallery);
      case ReceiptCameraAction.manual:
        widget.onManual();
      case ReceiptCameraAction.unavailable:
        // Kamera kustom tidak bisa dibuka (izin/perangkat): pakai kamera bawaan sistem.
        await _pickFromPicker(ImageSource.camera);
    }
  }

  Future<void> _pickFromPicker(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source);
      if (picked == null) return;
      await _process(picked.path);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.messageOf(e));
    }
  }

  Future<void> _process(String path) async {
    setState(() {
      _error = null;
      _parsed = null;
      _editing = false;
      _loading = true;
      _status = 'Mengompres foto...';
    });
    try {
      final bytes = await ImageCompressor.compressReceipt(path);
      if (!mounted) return;
      setState(() {
        _preview = bytes;
        _status = 'Membaca struk dengan AI (${ImageCompressor.sizeLabel(bytes.length)})...';
      });

      final parsed = await ref.read(transactionRepositoryProvider).scanReceipt(bytes);
      if (!mounted) return;
      setState(() {
        _parsed = parsed;
        _formKey = UniqueKey();
      });
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.messageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Simpan langsung dari kartu hasil. Bila kategori/dompet belum lengkap, buka formulir.
  Future<void> _saveDirect(ParsedTransaction parsed, String fallbackWalletId) async {
    final draft = draftFromParsed(parsed, fallbackWalletId);
    if (draft.walletId.isEmpty || draft.categoryId == null || draft.amount <= 0) {
      setState(() => _editing = true);
      showSnack(context, 'Lengkapi kategori, dompet, dan nominal dulu.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(transactionRepositoryProvider).create(draft);
      if (mounted) _finishAndClose(context, ref, 'Transaksi dari struk tersimpan');
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.messageOf(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    final wallets = ref.watch(walletsProvider).valueOrNull?.wallets ?? const [];
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final fallbackWalletId = wallets.isNotEmpty ? wallets.first.id : '';

    String categoryName = '-';
    String walletName = '-';
    if (parsed != null) {
      for (final c in categories) {
        if (c.id == parsed.suggestedCategoryId) categoryName = c.name;
      }
      final walletId = parsed.suggestedWalletId ?? fallbackWalletId;
      for (final w in wallets) {
        if (w.id == walletId) walletName = w.name;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Scan struk belanja', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'Data transaksi akan terisi otomatis dengan teknologi AI.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          ScanActionTile(
            primary: true,
            icon: Icons.photo_camera_outlined,
            title: 'Ambil Foto Struk',
            subtitle: 'Buka kamera untuk memindai',
            onTap: _loading || _saving ? null : _openCamera,
          ),
          const SizedBox(height: 9),
          ScanActionTile(
            icon: Icons.photo_library_outlined,
            title: 'Pilih dari Galeri',
            subtitle: 'Unggah foto struk tersimpan',
            onTap: _loading || _saving ? null : () => _pickFromPicker(ImageSource.gallery),
          ),
          if (_loading) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(_status, style: const TextStyle(color: AppColors.textSecondary)),
                ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.expense)),
          ],
          if (parsed != null && !_editing) ...[
            const SizedBox(height: 17),
            LastScanCard(
              bytes: _preview,
              merchant: parsed.merchantOrNote.isEmpty ? '-' : parsed.merchantOrNote,
              total: CurrencyFormatter.format(parsed.amount),
              category: categoryName,
              wallet: walletName,
              saving: _saving,
              onEdit: () => setState(() => _editing = true),
              onSave: () => _saveDirect(parsed, fallbackWalletId),
            ),
          ],
          if (parsed != null && _editing) ...[
            const SizedBox(height: 17),
            const InfoBanner(text: 'Hasil pembacaan struk. Periksa dulu sebelum disimpan.'),
            const SizedBox(height: 14),
            TransactionDraftForm(
              key: _formKey,
              initial: draftFromParsed(parsed, fallbackWalletId),
              isAiGenerated: true,
              attachmentUrl: parsed.attachmentUrl,
              submitLabel: 'Simpan Transaksi',
              onSubmit: (draft) async {
                await ref.read(transactionRepositoryProvider).create(draft);
                if (context.mounted) _finishAndClose(context, ref, 'Transaksi dari struk tersimpan');
              },
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 3: Manual
// ---------------------------------------------------------------------------

class _ManualTab extends ConsumerWidget {
  const _ManualTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 24),
      child: TransactionDraftForm(
        submitLabel: 'Simpan Transaksi',
        onSubmit: (draft) async {
          await ref.read(transactionRepositoryProvider).create(draft);
          if (context.mounted) _finishAndClose(context, ref, 'Transaksi tersimpan');
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 4: Transfer antar-dompet
// ---------------------------------------------------------------------------

class _TransferTab extends ConsumerStatefulWidget {
  const _TransferTab();

  @override
  ConsumerState<_TransferTab> createState() => _TransferTabState();
}

class _TransferTabState extends ConsumerState<_TransferTab> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _fromId;
  String? _toId;
  DateTime _date = DateTime.now();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final from = _fromId;
    final to = _toId;
    if (from == null || to == null) {
      setState(() => _error = 'Pilih dompet asal dan tujuan.');
      return;
    }
    if (from == to) {
      setState(() => _error = 'Dompet asal dan tujuan tidak boleh sama.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(transactionRepositoryProvider).create(
            TransactionDraft(
              type: TransactionType.transfer,
              amount: CurrencyFormatter.parse(_amount.text),
              walletId: from,
              targetWalletId: to,
              date: _date,
              note: _note.text,
            ),
          );
      if (mounted) _finishAndClose(context, ref, 'Transfer berhasil');
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.messageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 24),
      child: AsyncValueView(
        value: walletsAsync,
        onRetry: () => ref.invalidate(walletsProvider),
        data: (data) {
          final wallets = data.wallets;
          if (wallets.length < 2) {
            return const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Butuh minimal 2 dompet',
              message: 'Tambahkan dompet lain di beranda untuk memindahkan saldo.',
            );
          }
          final options = walletPickerOptions(wallets);
          return Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const InfoBanner(
                  text: 'Transfer memindahkan saldo antar-dompet dan tidak dihitung sebagai '
                      'pemasukan atau pengeluaran.',
                ),
                const SizedBox(height: 16),
                PickerField<String>(
                  label: 'Dari dompet',
                  options: options,
                  value: _fromId,
                  onChanged: (value) => setState(() => _fromId = value),
                ),
                const SizedBox(height: 14),
                PickerField<String>(
                  label: 'Ke dompet',
                  options: options.where((o) => o.value != _fromId).toList(),
                  value: _toId == _fromId ? null : _toId,
                  onChanged: (value) => setState(() => _toId = value),
                ),
                const SizedBox(height: 14),
                AmountField(controller: _amount),
                const SizedBox(height: 14),
                DateField(
                  label: 'Tanggal',
                  value: _date,
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                  onChanged: (picked) {
                    if (picked == null) return;
                    final now = DateTime.now();
                    setState(() {
                      _date = DateTime(picked.year, picked.month, picked.day, now.hour, now.minute);
                    });
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _note,
                  maxLength: 500,
                  decoration: appInputDecoration('Catatan (opsional)'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 4),
                  Text(_error!, style: const TextStyle(color: AppColors.expense)),
                ],
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Transfer Sekarang',
                  icon: Icons.swap_horiz_rounded,
                  loading: _loading,
                  onPressed: _submit,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
