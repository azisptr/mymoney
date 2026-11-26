import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/refresh_helper.dart';
import '../../../core/widgets/design_widgets.dart';
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/state_views.dart';
import '../../categories/data/category_repository.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';
import 'widgets/transaction_draft_form.dart';
import 'widgets/transaction_tile.dart';

class TransactionsHistoryScreen extends ConsumerStatefulWidget {
  const TransactionsHistoryScreen({super.key});

  @override
  ConsumerState<TransactionsHistoryScreen> createState() => _TransactionsHistoryScreenState();
}

class _TransactionsHistoryScreenState extends ConsumerState<TransactionsHistoryScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      ref.read(transactionsPagerProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final current = ref.read(transactionFilterProvider);
      ref.read(transactionFilterProvider.notifier).state = current.copyWith(search: value);
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(transactionsPagerProvider);
    await ref.read(transactionsPagerProvider.future);
  }

  void _openFilterSheet() {
    showAppSheet<void>(context, builder: (_) => const _CategoryFilterSheet());
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(transactionFilterProvider);
    final pageAsync = ref.watch(transactionsPagerProvider);
    final net = ref.watch(dashboardProvider).valueOrNull?.cashflow.net;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: PageHeader(
              eyebrow: DateFormatter.monthYear(DateTime.now()).toUpperCase(),
              title: 'Riwayat Transaksi',
              actions: [
                SquareIconButton(
                  icon: Icons.search_rounded,
                  tooltip: 'Cari',
                  active: _showSearch || filter.search.trim().isNotEmpty,
                  onTap: () => setState(() => _showSearch = !_showSearch),
                ),
                SquareIconButton(
                  icon: Icons.tune_rounded,
                  tooltip: 'Filter kategori',
                  active: filter.categoryId != null,
                  onTap: _openFilterSheet,
                ),
              ],
            ),
          ),
          if (_showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  _onSearchChanged(value);
                  setState(() {});
                },
                autofocus: true,
                decoration: appInputDecoration(
                  'Cari catatan / merchant',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                            setState(() {});
                          },
                        ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                FilterPill(
                  label: 'Semua',
                  selected: filter.type == null,
                  onTap: () => ref.read(transactionFilterProvider.notifier).state =
                      filter.copyWith(clearType: true),
                ),
                for (final type in TransactionType.values)
                  FilterPill(
                    label: type.label,
                    selected: filter.type == type,
                    onTap: () => ref.read(transactionFilterProvider.notifier).state =
                        filter.copyWith(type: type),
                  ),
              ],
            ),
          ),
          if (net != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: _NetCashflowBar(net: net),
            ),
          const SizedBox(height: 4),
          Expanded(
            child: AsyncValueView<TransactionsPage>(
              value: pageAsync,
              onRetry: () => ref.invalidate(transactionsPagerProvider),
              data: (page) {
                if (page.items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 320,
                          child: EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: filter.isActive
                                ? 'Tidak ada transaksi yang cocok'
                                : 'Belum ada transaksi',
                            message: filter.isActive
                                ? 'Coba ubah kata kunci atau filter.'
                                : 'Tekan tombol + untuk mencatat transaksi pertamamu.',
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: _GroupedList(
                    page: page,
                    controller: _scrollController,
                    onTapItem: (item) => _showDetail(context, item),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDetail(BuildContext context, TransactionItem item) {
    return showAppSheet<void>(
      context,
      builder: (_) => _TransactionDetailSheet(item: item, onEdit: _showEdit),
    );
  }

  Future<void> _showEdit(TransactionItem item) {
    return showAppSheet<void>(
      context,
      builder: (sheetContext) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHeader(title: 'Ubah Transaksi'),
            TransactionDraftForm(
              initial: draftFromItem(item),
              submitLabel: 'Simpan Perubahan',
              onSubmit: (draft) async {
                await ref.read(transactionRepositoryProvider).update(item.id, draft);
                refreshFinanceData(ref);
                if (sheetContext.mounted) {
                  final messenger = ScaffoldMessenger.of(sheetContext);
                  Navigator.of(sheetContext).pop();
                  messenger.showSnackBar(const SnackBar(content: Text('Transaksi diperbarui')));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NetCashflowBar extends StatelessWidget {
  const _NetCashflowBar({required this.net});

  final double net;

  @override
  Widget build(BuildContext context) {
    final positive = net >= 0;
    final color = positive ? AppColors.emeraldLight : AppColors.coralSoft;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [color.withValues(alpha: 0.11), AppColors.cardSurface],
        ),
      ),
      child: Row(
        children: [
          ToneIcon(
            icon: positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: color,
            size: 38,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Arus kas bersih siklus ini',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${positive ? '+' : '-'}${CurrencyFormatter.format(net.abs())}',
                  style: AppTheme.money(size: 17, weight: FontWeight.w800, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sheet filter kategori (tombol ikon filter di header).
class _CategoryFilterSheet extends ConsumerWidget {
  const _CategoryFilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHeader(title: 'Filter Kategori', subtitle: 'Tampilkan transaksi dari satu kategori'),
            Wrap(
              spacing: 0,
              runSpacing: 8,
              children: [
                FilterPill(
                  label: 'Semua kategori',
                  selected: filter.categoryId == null,
                  onTap: () {
                    ref.read(transactionFilterProvider.notifier).state =
                        filter.copyWith(clearCategory: true);
                    Navigator.of(context).pop();
                  },
                ),
                for (final c in categories)
                  FilterPill(
                    label: c.name,
                    selected: filter.categoryId == c.id,
                    onTap: () {
                      ref.read(transactionFilterProvider.notifier).state =
                          filter.copyWith(categoryId: c.id);
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu kelompok hari: judul, total pengeluaran, dan daftar transaksi.
class _DayGroup {
  _DayGroup(this.title, this.date);

  final String title;
  final String? date;
  final List<TransactionItem> items = [];

  double get expenseTotal => items
      .where((i) => i.type == TransactionType.expense)
      .fold<double>(0, (sum, i) => sum + i.amount);
}

class _GroupedList extends StatelessWidget {
  const _GroupedList({
    required this.page,
    required this.controller,
    required this.onTapItem,
  });

  final TransactionsPage page;
  final ScrollController controller;
  final void Function(TransactionItem item) onTapItem;

  List<_DayGroup> _buildGroups() {
    final groups = <_DayGroup>[];
    String? lastKey;
    for (final item in page.items) {
      final key = DateFormatter.groupKey(item.transactionDate);
      if (key != lastKey) {
        final label = DateFormatter.groupLabel(item.transactionDate);
        final relative = label == 'Hari ini' || label == 'Kemarin';
        groups.add(_DayGroup(
          relative ? (label == 'Hari ini' ? 'Hari Ini' : label) : label,
          relative ? DateFormatter.shortDay(item.transactionDate) : null,
        ));
        lastKey = key;
      }
      groups.last.items.add(item);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final groups = _buildGroups();
    return ListView.builder(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 130),
      itemCount: groups.length + 1,
      itemBuilder: (context, index) {
        if (index == groups.length) {
          if (page.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            );
          }
          return const SizedBox(height: 8);
        }
        final group = groups[index];
        final total = group.expenseTotal;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(1, 18, 1, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            group.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (group.date != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            group.date!,
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (total > 0)
                    Text(
                      '-${CurrencyFormatter.format(total)}',
                      style: AppTheme.money(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            TransactionListCard(items: group.items, onTapItem: onTapItem),
          ],
        );
      },
    );
  }
}

class _TransactionDetailSheet extends ConsumerStatefulWidget {
  const _TransactionDetailSheet({required this.item, required this.onEdit});

  final TransactionItem item;
  final Future<void> Function(TransactionItem item) onEdit;

  @override
  ConsumerState<_TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends ConsumerState<_TransactionDetailSheet> {
  bool _busy = false;

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus transaksi?'),
        content: const Text('Saldo dompet akan dikembalikan seperti sebelum transaksi ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus', style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(transactionRepositoryProvider).delete(widget.item.id);
      refreshFinanceData(ref);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(const SnackBar(content: Text('Transaksi dihapus')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, ApiException.messageOf(e), error: true);
      }
    }
  }

  void _edit() {
    Navigator.of(context).pop();
    widget.onEdit(widget.item);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isTransfer = item.type == TransactionType.transfer;
    final isIncome = item.type == TransactionType.income;
    final amountColor = isTransfer
        ? AppColors.textPrimary
        : (isIncome ? AppColors.income : AppColors.expense);
    final prefix = isTransfer ? '' : (isIncome ? '+' : '-');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHeader(title: 'Detail Transaksi'),
          Center(
            child: Text(
              '$prefix${CurrencyFormatter.format(item.amount)}',
              style: AppTheme.money(size: 30, weight: FontWeight.w800, color: amountColor),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(item.type.label, style: const TextStyle(color: AppColors.textSecondary)),
          ),
          const SizedBox(height: 20),
          _DetailRow(label: 'Catatan', value: item.title),
          if (!isTransfer && item.category != null)
            _DetailRow(label: 'Kategori', value: item.category!.name),
          _DetailRow(
            label: isTransfer ? 'Dari dompet' : 'Dompet',
            value: item.wallet?.name ?? '-',
          ),
          if (isTransfer) _DetailRow(label: 'Ke dompet', value: item.targetWallet?.name ?? '-'),
          _DetailRow(
            label: 'Tanggal',
            value:
                '${DateFormatter.day(item.transactionDate)}, ${DateFormatter.time(item.transactionDate)}',
          ),
          if (item.isAiGenerated) const _DetailRow(label: 'Sumber', value: 'Dicatat dengan AI'),
          if (item.attachmentUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                ApiConstants.absoluteUrl(item.attachmentUrl!),
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              if (!isTransfer)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _edit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Ubah'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  ),
                ),
              if (!isTransfer) const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.expense,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
