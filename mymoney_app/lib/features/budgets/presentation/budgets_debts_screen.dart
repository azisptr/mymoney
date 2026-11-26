import 'package:flutter/material.dart';

import '../../../core/widgets/design_widgets.dart';
import '../../bills/presentation/bills_tab.dart';
import '../../debts/presentation/debts_tab.dart';
import '../../goals/presentation/goals_tab.dart';
import 'budgets_tab.dart';

/// Layar gabungan: Anggaran, Tabungan, Tagihan Rutin, dan Utang-Piutang.
class BudgetsDebtsScreen extends StatefulWidget {
  const BudgetsDebtsScreen({super.key});

  @override
  State<BudgetsDebtsScreen> createState() => _BudgetsDebtsScreenState();
}

class _BudgetsDebtsScreenState extends State<BudgetsDebtsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _items = [
    SegmentedTabItem(Icons.pie_chart_outline_rounded, 'Anggaran'),
    SegmentedTabItem(Icons.savings_outlined, 'Tabungan'),
    SegmentedTabItem(Icons.event_repeat_rounded, 'Tagihan'),
    SegmentedTabItem(Icons.handshake_outlined, 'Utang'),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  /// Tombol + di header membuka formulir sesuai tab yang aktif.
  void _add() {
    switch (_tabs.index) {
      case 0:
        showBudgetSheet(context);
      case 1:
        showGoalFormSheet(context);
      case 2:
        showBillFormSheet(context);
      default:
        showDebtFormSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: PageHeader(
              eyebrow: 'KELOLA KEUANGAN',
              title: 'Anggaran & Kewajiban',
              titleSize: 20,
              actions: [
                SquareIconButton(icon: Icons.add_rounded, tooltip: 'Tambah', onTap: _add),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: SegmentedTabs(controller: _tabs, items: _items),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: const [
                BudgetsTab(),
                GoalsTab(),
                BillsTab(),
                DebtsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
