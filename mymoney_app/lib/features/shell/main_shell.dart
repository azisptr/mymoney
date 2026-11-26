import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/design_widgets.dart';
import '../budgets/presentation/budgets_debts_screen.dart';
import '../dashboard/presentation/home_dashboard_screen.dart';
import '../intelligence/presentation/intelligence_screen.dart';
import '../transactions/presentation/quick_add_bottom_sheet.dart';
import '../transactions/presentation/transactions_history_screen.dart';
import 'shell_providers.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const _items = <({IconData icon, IconData activeIcon, String label})>[
    (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'Transaksi'),
    (icon: Icons.calendar_month_outlined, activeIcon: Icons.calendar_month, label: 'Anggaran'),
    (icon: Icons.auto_awesome_outlined, activeIcon: Icons.auto_awesome, label: 'AI Insight'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(shellIndexProvider);

    Widget navItem(int i) {
      final selected = index == i;
      final item = _items[i];
      final color = selected ? AppColors.indigoSoft : AppColors.textMuted;
      return Expanded(
        child: InkWell(
          onTap: () => ref.read(shellIndexProvider.notifier).state = i,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? item.activeIcon : item.icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                item.label,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: color),
              ),
            ],
          ),
        ),
      );
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: index,
        children: const [
          HomeDashboardScreen(),
          TransactionsHistoryScreen(),
          BudgetsDebtsScreen(),
          IntelligenceScreen(),
        ],
      ),
      floatingActionButton: GradientFab(onPressed: () => showQuickAddSheet(context)),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: Container(
        height: 68 + bottomInset,
        padding: EdgeInsets.fromLTRB(13, 4, 13, bottomInset),
        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: 0.98),
          border: const Border(top: BorderSide(color: AppColors.navBorder)),
        ),
        child: Row(
          children: [
            navItem(0),
            navItem(1),
            const SizedBox(width: 72),
            navItem(2),
            navItem(3),
          ],
        ),
      ),
    );
  }
}
