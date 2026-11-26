import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/design_widgets.dart';
import '../../../core/widgets/form_helpers.dart';
import '../../../core/widgets/input_fields.dart';
import '../../../core/widgets/state_views.dart';
import '../data/intelligence_models.dart';
import '../data/intelligence_repository.dart';

Color healthColor(int score) {
  if (score >= 75) return AppColors.income;
  if (score >= 50) return AppColors.warning;
  return AppColors.expense;
}

String healthLabel(int score) {
  if (score >= 75) return 'Sehat';
  if (score >= 50) return 'Cukup';
  return 'Perlu perhatian';
}

class IntelligenceScreen extends ConsumerStatefulWidget {
  const IntelligenceScreen({super.key});

  @override
  ConsumerState<IntelligenceScreen> createState() => _IntelligenceScreenState();
}

class _IntelligenceScreenState extends ConsumerState<IntelligenceScreen> {
  bool _generating = false;

  Future<void> _generate() async {
    if (_generating) return;
    setState(() => _generating = true);
    try {
      await ref.read(intelligenceRepositoryProvider).generate();
      ref.invalidate(insightsProvider);
      await ref.read(insightsProvider.future);
    } catch (e) {
      if (mounted) showSnack(context, ApiException.messageOf(e), error: true);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final insights = ref.watch(insightsProvider);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: PageHeader(
              eyebrow: 'LAPORAN AI',
              title: 'Spending Intelligence',
              titleSize: 20,
              actions: [_RefreshButton(loading: _generating, onTap: _generate)],
            ),
          ),
          Expanded(
            child: AsyncValueView<InsightsResponse>(
              value: insights,
              onRetry: () => ref.invalidate(insightsProvider),
              data: (data) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(insightsProvider);
                  await ref.read(insightsProvider.future);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 130),
                  children: [
                    _MonthChip(label: _monthLabel(data.metrics)),
                    const SizedBox(height: 12),
                    if (data.insight == null)
                      _NoInsightCard(generating: _generating, onGenerate: _generate)
                    else ...[
                      _HealthCard(insight: data.insight!, metrics: data.metrics),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(1, 20, 1, 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Insight untuk Kamu',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                            TintBadge(
                              text: 'Dibuat AI',
                              color: AppColors.indigoLight,
                              icon: Icons.auto_awesome,
                              fontSize: 10,
                            ),
                          ],
                        ),
                      ),
                      if (data.insight!.recommendations.isEmpty)
                        const Text(
                          'Belum ada rekomendasi spesifik untuk periode ini.',
                          style: TextStyle(color: AppColors.textSecondary),
                        )
                      else
                        for (final rec in data.insight!.recommendations)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: _RecommendationCard(rec: rec),
                          ),
                    ],
                    const SizedBox(height: 4),
                    _BreakdownCard(metrics: data.metrics, monthLabel: _monthLabel(data.metrics)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _monthLabel(InsightMetrics m) {
    if (m.month >= 1 && m.month <= 12 && m.year > 0) {
      return DateFormatter.monthYear(DateTime(m.year, m.month));
    }
    return m.label;
  }
}

class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.loading, required this.onTap});

  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: loading ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                loading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.indigoPale),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16, color: AppColors.indigoPale),
                const SizedBox(width: 6),
                const Text(
                  'Refresh AI',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.indigoPale),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_month_outlined, size: 16, color: Color(0xFFCBD5E1)),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFCBD5E1)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.insight, required this.metrics});

  final AiInsight insight;
  final InsightMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final color = healthColor(insight.healthScore);

    final saving = metrics.savingsRatio;
    final budgetCompliance = metrics.budgetCount > 0
        ? (metrics.budgetCount - metrics.budgetExceeded) / metrics.budgetCount * 100
        : null;
    final debtRatio = metrics.income > 0 ? metrics.debtOutstanding / metrics.income * 100 : null;

    String pct(double? v) => v == null ? '-' : '${v.clamp(0, 999).toStringAsFixed(0)}%';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.34)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.64],
          colors: [AppColors.primary.withValues(alpha: 0.13), AppColors.cardSurface],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome, size: 15, color: AppColors.indigoLight),
                  SizedBox(width: 5),
                  Text(
                    'FINANCIAL HEALTH SCORE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AppColors.indigoLight,
                    ),
                  ),
                ],
              ),
              Text(
                'AI ${DateFormatter.shortDay(insight.createdAt)}',
                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: CustomPaint(
                  painter: _RingPainter(score: insight.healthScore),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${insight.healthScore}',
                              style: AppTheme.money(size: 28, weight: FontWeight.w800)
                                  .copyWith(letterSpacing: -1.5, height: 1),
                            ),
                            const SizedBox(width: 2),
                            const Text('/ 100', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Kondisi: ${healthLabel(insight.healthScore)}',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _Kpi(color: AppColors.income, label: 'Rasio Tabungan', value: pct(saving)),
                    _Kpi(color: AppColors.primary, label: 'Kepatuhan Budget', value: pct(budgetCompliance)),
                    _Kpi(color: AppColors.expense, label: 'Rasio Utang', value: pct(debtRatio), last: true),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 11),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Text(
              insight.summaryText,
              style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.color, required this.label, required this.value, this.last = false});

  final Color color;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Cincin skor: lintasan abu-abu + busur gradien Emerald ke Indigo sebesar skor.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.score});

  final int score;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFF26354A);
    canvas.drawArc(rect, 0, math.pi * 2, false, track);

    final fraction = (score / 100).clamp(0.0, 1.0);
    if (fraction <= 0) return;
    final sweep = math.pi * 2 * fraction;
    final value = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2,
        colors: const [AppColors.income, AppColors.primary, AppColors.income],
        transform: const GradientRotation(0),
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, value);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.score != score;
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.rec});

  final InsightRecommendation rec;

  @override
  Widget build(BuildContext context) {
    final saving = rec.estimatedMonthlySaving > 0;
    final color = saving ? AppColors.emeraldLight : AppColors.amberSoft;
    final border = saving ? AppColors.income : AppColors.warning;

    return Container(
      decoration: BoxDecoration(
        color: border,
        borderRadius: BorderRadius.circular(13),
      ),
      padding: const EdgeInsets.only(left: 3),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: const BorderRadius.horizontal(right: Radius.circular(12), left: Radius.circular(10)),
          border: const Border(
            top: BorderSide(color: AppColors.border),
            right: BorderSide(color: AppColors.border),
            bottom: BorderSide(color: AppColors.border),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ToneIcon(
              icon: saving ? Icons.trending_up_rounded : Icons.lightbulb_outline_rounded,
              color: color,
              size: 38,
              radius: 10,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rec.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    rec.description,
                    style: const TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.textSecondary),
                  ),
                  if (saving) ...[
                    const SizedBox(height: 7),
                    Text(
                      'Potensi hemat ${CurrencyFormatter.format(rec.estimatedMonthlySaving)}/bulan',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.emeraldLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownCard extends StatefulWidget {
  const _BreakdownCard({required this.metrics, required this.monthLabel});

  final InsightMetrics metrics;
  final String monthLabel;

  @override
  State<_BreakdownCard> createState() => _BreakdownCardState();
}

class _BreakdownCardState extends State<_BreakdownCard> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final shares = widget.metrics.expenseBreakdown;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pengeluaran per Kategori', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(widget.monthLabel, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
          const SizedBox(height: 12),
          if (shares.isEmpty)
            const SizedBox(
              height: 130,
              child: EmptyState(
                icon: Icons.pie_chart_outline,
                title: 'Belum ada pengeluaran',
                message: 'Grafik muncul setelah ada transaksi pengeluaran bulan ini.',
              ),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 124,
                  height: 124,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 40,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              final index = response?.touchedSection?.touchedSectionIndex ?? -1;
                              if (index != _touched) setState(() => _touched = index);
                            },
                          ),
                          sections: [
                            for (var i = 0; i < shares.length; i++)
                              PieChartSectionData(
                                value: shares[i].total <= 0 ? 0.0001 : shares[i].total,
                                color: AppColors.fromHex(shares[i].colorHex),
                                radius: i == _touched ? 19 : 16,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            CurrencyFormatter.compact(
                              _touched >= 0 && _touched < shares.length
                                  ? shares[_touched].total
                                  : widget.metrics.expense,
                            ),
                            style: AppTheme.money(size: 12.5, weight: FontWeight.w800),
                          ),
                          Text(
                            _touched >= 0 && _touched < shares.length ? shares[_touched].name : 'Total',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 9.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      for (var i = 0; i < shares.length; i++)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            border: i == shares.length - 1
                                ? null
                                : const Border(bottom: BorderSide(color: Color(0xFF273449))),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: AppColors.fromHex(shares[i].colorHex),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  shares[i].name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ),
                              Text(
                                '${shares[i].percent.toStringAsFixed(0)}%',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _NoInsightCard extends StatelessWidget {
  const _NoInsightCard({required this.generating, required this.onGenerate});

  final bool generating;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.34)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.64],
          colors: [AppColors.primary.withValues(alpha: 0.13), AppColors.cardSurface],
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome, size: 38, color: AppColors.indigoSoft),
          const SizedBox(height: 12),
          const Text('Belum ada analisis AI', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 6),
          const Text(
            'AI akan menilai kesehatan keuanganmu dan memberi rekomendasi berdasarkan ringkasan pengeluaran bulan ini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Analisis Sekarang',
            icon: Icons.auto_awesome,
            loading: generating,
            onPressed: onGenerate,
          ),
        ],
      ),
    );
  }
}
