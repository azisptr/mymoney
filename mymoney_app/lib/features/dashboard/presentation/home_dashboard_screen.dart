import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/design_widgets.dart';
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../shell/shell_providers.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/presentation/wallet_sheets.dart';
import '../data/dashboard_models.dart';
import '../data/dashboard_repository.dart';

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);

    return SafeArea(
      bottom: false,
      child: AsyncValueView<DashboardData>(
        value: dashboard,
        onRetry: () => ref.invalidate(dashboardProvider),
        data: (data) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dashboardProvider);
            await ref.read(dashboardProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 130),
            children: [
              _Header(data: data),
              const SizedBox(height: 16),
              _SafeToSpendCard(data: data),
              _SectionRow(
                title: 'Dompet Saya',
                actionLabel: '+ Tambah',
                onAction: () => showAddWalletSheet(context),
              ),
              _WalletStrip(wallets: data.wallets),
              const SizedBox(height: 12),
              _CashflowGrid(cashflow: data.cashflow),
              _SectionRow(
                title: 'Transaksi Terakhir',
                actionLabel: 'Lihat semua',
                onAction: () => ref.read(shellIndexProvider.notifier).state = 1,
              ),
              if (data.recentTransactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada transaksi',
                    message: 'Tekan tombol + lalu ketik "Kopi 25rb" untuk mencoba AI Cepat.',
                  ),
                )
              else
                TransactionListCard(items: data.recentTransactions, showDate: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({required this.title, required this.actionLabel, required this.onAction});

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(1, 20, 1, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.indigoSoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final firstName = user?.firstName ?? data.userName;

    final hour = DateTime.now().hour;
    final greeting = hour < 11
        ? 'Selamat Pagi,'
        : hour < 15
            ? 'Selamat Siang,'
            : hour < 18
                ? 'Selamat Sore,'
                : 'Selamat Malam,';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greeting, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                  const SizedBox(height: 2),
                  Text(
                    firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.9),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              color: AppColors.surface,
              onSelected: (value) async {
                if (value == 'payday') {
                  await _changePayday(context, ref, data.cycle.paydayDate);
                } else if (value == 'logout') {
                  await ref.read(authControllerProvider.notifier).logout();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(user?.email ?? '', style: const TextStyle(fontSize: 12)),
                ),
                const PopupMenuItem<String>(value: 'payday', child: Text('Ubah tanggal gajian')),
                const PopupMenuItem<String>(value: 'logout', child: Text('Keluar')),
              ],
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(Icons.person_outline_rounded, size: 21, color: Color(0xFFCBD5E1)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.worthPill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.worthPillBorder),
          ),
          child: Row(
            children: [
              const Text('Total Kekayaan', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              const Spacer(),
              Flexible(
                child: Text(
                  CurrencyFormatter.format(data.netWorth),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.money(size: 14, weight: FontWeight.w700, color: const Color(0xFFF8FAFC)),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _changePayday(BuildContext context, WidgetRef ref, int current) async {
    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) {
        var value = current;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Tanggal gajian'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Tanggal $value',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                Slider(
                  value: value.toDouble(),
                  min: 1,
                  max: 31,
                  divisions: 30,
                  label: '$value',
                  onChanged: (v) => setState(() => value = v.round()),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
              TextButton(onPressed: () => Navigator.of(ctx).pop(value), child: const Text('Simpan')),
            ],
          ),
        );
      },
    );
    if (selected == null || selected == current) return;
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(paydayDate: selected);
      ref.invalidate(dashboardProvider);
    } catch (_) {
      if (context.mounted) showSnack(context, 'Gagal menyimpan tanggal gajian', error: true);
    }
  }
}

class _SafeToSpendCard extends StatelessWidget {
  const _SafeToSpendCard({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final safe = data.safeToSpend;
    final cycle = data.cycle;
    final exhausted = safe.availableAmount <= 0;

    final budgetBased = safe.isBudgetBased && safe.budgetRemainingPercent != null;
    final progressLabel = budgetBased ? 'Sisa anggaran bulanan' : 'Siklus gajian berjalan';
    final progressPercent = budgetBased
        ? safe.budgetRemainingPercent!.clamp(0.0, 100.0)
        : cycle.elapsedPercent.clamp(0.0, 100.0);

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.indigoSoft.withValues(alpha: 0.55)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.58, 1],
          colors: [
            AppColors.primary.withValues(alpha: 0.38),
            AppColors.surface.withValues(alpha: 0.85),
            AppColors.income.withValues(alpha: 0.16),
          ],
        ),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.16), blurRadius: 36, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Batas Aman Hari Ini',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.indigoPale),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.indigoLight.withValues(alpha: 0.3)),
                ),
                child: const Icon(Icons.auto_awesome, size: 16, color: AppColors.indigoPale),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(safe.dailyAmount),
              style: AppTheme.money(size: 34, weight: FontWeight.w800, color: Colors.white)
                  .copyWith(letterSpacing: -1.6),
            ),
          ),
          const SizedBox(height: 2),
          if (exhausted)
            Text(
              safe.isBudgetBased
                  ? 'Anggaran siklus ini sudah habis. Tahan dulu pengeluaran ya.'
                  : 'Saldo dompet likuid tidak mencukupi untuk sisa siklus.',
              style: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1)),
            )
          else
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1)),
                children: [
                  TextSpan(text: '${cycle.daysRemaining} hari menuju gajian '),
                  TextSpan(
                    text: '(Tgl ${cycle.paydayDate})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(progressLabel, style: const TextStyle(fontSize: 11, color: Color(0xFFCBD5E1))),
              Text(
                '${progressPercent.toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 7),
          SlimProgress(value: progressPercent / 100),
          if (safe.unpaidBills > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_repeat, size: 16, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Dicadangkan untuk ${safe.unpaidBillCount} tagihan rutin: '
                      '${CurrencyFormatter.format(safe.unpaidBills)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WalletStrip extends StatelessWidget {
  const _WalletStrip({required this.wallets});

  final List<Wallet> wallets;

  @override
  Widget build(BuildContext context) {
    if (wallets.isEmpty) {
      return AppCard(
        onTap: () => showAddWalletSheet(context),
        child: const Row(
          children: [
            Icon(Icons.add_circle_outline, color: AppColors.indigoSoft),
            SizedBox(width: 10),
            Text('Tambah dompet pertamamu', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: wallets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final wallet = wallets[index];
          final color = AppColors.fromHex(wallet.colorHex, fallback: AppColors.primary);
          final fillEnd = Color.lerp(AppColors.surface, color, 0.5)!;
          final border = Color.lerp(AppColors.border, color, 0.45)!;
          return SizedBox(
            width: 168,
            child: Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: border),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [fillEnd, AppColors.surface],
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => showWalletDetailSheet(context, wallet),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                wallet.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFF8FAFC),
                                ),
                              ),
                            ),
                            Icon(
                              IconMapper.byName(
                                wallet.icon,
                                fallback: IconMapper.walletTypeIcon(wallet.type.api),
                              ),
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Saldo tersedia',
                              style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                CurrencyFormatter.format(wallet.balance),
                                style: AppTheme.money(
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: wallet.balance < 0 ? AppColors.coralSoft : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CashflowGrid extends StatelessWidget {
  const _CashflowGrid({required this.cashflow});

  final CashflowSummary cashflow;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: StatTile(
            icon: Icons.arrow_upward_rounded,
            color: AppColors.emeraldLight,
            label: 'Pemasukan',
            value: CurrencyFormatter.format(cashflow.income),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: StatTile(
            icon: Icons.arrow_downward_rounded,
            color: AppColors.coralSoft,
            label: 'Pengeluaran',
            value: CurrencyFormatter.format(cashflow.expense),
          ),
        ),
      ],
    );
  }
}
