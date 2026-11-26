import { BadRequestException, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { Type } from '@google/genai';
import { PrismaService } from '../../database/prisma.service';
import { round2, toNumber } from '../../common/utils/money.util';
import {
  currentYearMonth,
  getMonthRange,
  periodLabel,
  toLocal,
} from '../../common/utils/period.util';
import { AnalyticsService } from '../analytics/analytics.service';
import { GeminiService } from '../ai/gemini.service';
import { BudgetsService } from '../budgets/budgets.service';
import { InsightQueryDto } from './dto/insight.dto';

export interface InsightRecommendation {
  title: string;
  description: string;
  estimatedMonthlySaving: number;
}

interface RawInsight {
  healthScore?: number;
  summaryText?: string;
  recommendations?: Array<{
    title?: string;
    description?: string;
    estimatedMonthlySaving?: number;
  }>;
}

const INSIGHT_SCHEMA = {
  type: Type.OBJECT,
  properties: {
    healthScore: { type: Type.INTEGER, description: 'Skor kesehatan finansial 0-100' },
    summaryText: { type: Type.STRING, description: 'Ringkasan evaluasi 2-4 kalimat' },
    recommendations: {
      type: Type.ARRAY,
      minItems: '3',
      maxItems: '3',
      items: {
        type: Type.OBJECT,
        properties: {
          title: { type: Type.STRING },
          description: { type: Type.STRING },
          estimatedMonthlySaving: {
            type: Type.NUMBER,
            description: 'Perkiraan penghematan per bulan dalam Rupiah',
          },
        },
        required: ['title', 'description', 'estimatedMonthlySaving'],
        propertyOrdering: ['title', 'description', 'estimatedMonthlySaving'],
      },
    },
  },
  required: ['healthScore', 'summaryText', 'recommendations'],
  propertyOrdering: ['healthScore', 'summaryText', 'recommendations'],
};

const SYSTEM_INSTRUCTION = [
  'Kamu adalah penasihat keuangan pribadi yang praktis dan suportif untuk pengguna di Indonesia.',
  'Kamu menerima ringkasan keuangan satu bulan yang SUDAH diagregasi (angka dalam Rupiah). Jangan mengarang angka lain.',
  'Beri healthScore 0-100 dengan pertimbangan: rasio tabungan (>=20% baik), kepatuhan anggaran (sedikit kategori melewati batas), beban utang terhadap pemasukan, dan tren pengeluaran dibanding bulan lalu.',
  'Bila data bulan berjalan masih sedikit atau belum ada pemasukan, nilai dengan hati-hati dan sebutkan keterbatasan data di summaryText.',
  'summaryText: 2-4 kalimat bahasa Indonesia yang ramah dan spesifik.',
  'recommendations: TEPAT 3 saran penghematan konkret dan terukur, mengacu pada kategori pengeluaran terbesar. estimatedMonthlySaving harus realistis (tidak melebihi total pengeluaran kategori terkait).',
].join('\n');

@Injectable()
export class IntelligenceService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly analytics: AnalyticsService,
    private readonly budgets: BudgetsService,
    private readonly gemini: GeminiService,
  ) {}

  /** Ambil insight cache terbaru untuk periode + metrik terkini (dihitung SQL, tanpa AI). */
  async getInsight(userId: string, query: InsightQueryDto) {
    const { year, month } = this.resolvePeriod(query);
    const [metrics, insight] = await Promise.all([
      this.buildMetrics(userId, year, month),
      this.prisma.aiInsight.findFirst({
        where: { userId, periodLabel: periodLabel(year, month) },
        orderBy: { createdAt: 'desc' },
      }),
    ]);
    return { insight: insight ? this.toDto(insight) : null, metrics };
  }

  /** Agregasi SQL dahulu, kirim ringkasan ke Gemini, lalu simpan hasilnya sebagai cache. */
  async generate(userId: string, query: InsightQueryDto) {
    const { year, month } = this.resolvePeriod(query);
    const metrics = await this.buildMetrics(userId, year, month);

    if (metrics.transactionCount === 0) {
      throw new BadRequestException(
        'Belum ada transaksi pada periode ini. Catat beberapa transaksi dulu untuk dianalisis.',
      );
    }

    // Payload ringkas (hemat token): tanpa ikon/warna, kategori teratas saja.
    const payload = {
      periode: metrics.period.label,
      pemasukan: metrics.income,
      pengeluaran: metrics.expense,
      rasioTabunganPersen: metrics.savingsRatio,
      pengeluaranBulanLalu: metrics.previousExpense,
      perubahanPengeluaranPersen: metrics.expenseChangePercent,
      rataRataPengeluaranHarian: metrics.dailyAverageExpense,
      jumlahTransaksi: metrics.transactionCount,
      kategoriPengeluaranTeratas: metrics.expenseBreakdown.slice(0, 6).map((c) => ({
        kategori: c.name,
        total: c.total,
        persen: c.percent,
      })),
      anggaran: metrics.budget,
      sisaUtang: metrics.debtOutstanding,
      sisaPiutang: metrics.receivableOutstanding,
    };

    const raw = await this.gemini.generateJson<RawInsight>({
      systemInstruction: SYSTEM_INSTRUCTION,
      prompt: `Data keuangan teragregasi:\n${JSON.stringify(payload)}`,
      schema: INSIGHT_SCHEMA,
      temperature: 0.4,
    });

    const healthScore = Math.min(100, Math.max(0, Math.round(Number(raw.healthScore ?? 0))));
    const summaryText = (raw.summaryText ?? '').trim();
    const recommendations: InsightRecommendation[] = (raw.recommendations ?? [])
      .filter((r) => r.title && r.description)
      .slice(0, 3)
      .map((r) => ({
        title: String(r.title).trim(),
        description: String(r.description).trim(),
        estimatedMonthlySaving: Math.max(0, round2(Number(r.estimatedMonthlySaving ?? 0))),
      }));

    if (!summaryText || recommendations.length === 0) {
      throw new BadRequestException('AI tidak menghasilkan analisis yang lengkap. Silakan coba lagi.');
    }

    const saved = await this.prisma.aiInsight.create({
      data: {
        userId,
        periodLabel: metrics.period.label,
        healthScore,
        summaryText,
        recommendations: recommendations as unknown as Prisma.InputJsonValue,
      },
    });
    return { insight: this.toDto(saved), metrics };
  }

  private resolvePeriod(query: InsightQueryDto) {
    const now = currentYearMonth();
    return { year: query.year ?? now.year, month: query.month ?? now.month };
  }

  private toDto(insight: {
    id: string;
    periodLabel: string;
    healthScore: number | null;
    summaryText: string;
    recommendations: Prisma.JsonValue;
    createdAt: Date;
  }) {
    return {
      id: insight.id,
      periodLabel: insight.periodLabel,
      healthScore: insight.healthScore ?? 0,
      summaryText: insight.summaryText,
      recommendations: (insight.recommendations as unknown as InsightRecommendation[]) ?? [],
      createdAt: insight.createdAt,
    };
  }

  private async buildMetrics(userId: string, year: number, month: number) {
    const { start, end } = getMonthRange(year, month);
    const prev = getMonthRange(month === 1 ? year - 1 : year, month === 1 ? 12 : month - 1);

    const [current, previous, breakdown, budgetProgress, debts] = await Promise.all([
      this.analytics.totals(userId, start, end),
      this.analytics.totals(userId, prev.start, prev.end),
      this.analytics.categoryBreakdown(userId, start, end),
      this.budgets.getProgress(userId, { month, year }),
      this.prisma.debtReceivable.findMany({
        where: { userId, status: { not: 'PAID' } },
        select: { type: true, totalAmount: true, paidAmount: true },
      }),
    ]);

    const outstanding = (type: 'DEBT' | 'RECEIVABLE') =>
      round2(
        debts
          .filter((d) => d.type === type)
          .reduce((s, d) => s + toNumber(d.totalAmount) - toNumber(d.paidAmount), 0),
      );

    // Hari yang sudah berlalu pada bulan tersebut (untuk rata-rata harian).
    const nowLocal = toLocal(new Date());
    const isCurrent = nowLocal.getUTCFullYear() === year && nowLocal.getUTCMonth() + 1 === month;
    const daysInPeriod = Math.round((end.getTime() - start.getTime()) / 86_400_000);
    const daysElapsed = isCurrent ? Math.max(1, nowLocal.getUTCDate()) : daysInPeriod;

    const savingsRatio =
      current.income > 0 ? round2(((current.income - current.expense) / current.income) * 100) : null;
    const expenseChangePercent =
      previous.expense > 0
        ? round2(((current.expense - previous.expense) / previous.expense) * 100)
        : null;

    return {
      period: { month, year, label: periodLabel(year, month) },
      income: current.income,
      expense: current.expense,
      net: current.net,
      savingsRatio,
      previousExpense: previous.expense,
      expenseChangePercent,
      transactionCount: current.transactionCount,
      dailyAverageExpense: round2(current.expense / daysElapsed),
      expenseBreakdown: breakdown.filter((b) => b.type === 'EXPENSE'),
      budget: {
        count: budgetProgress.items.length,
        exceeded: budgetProgress.items.filter((i) => i.status === 'EXCEEDED').length,
        warning: budgetProgress.items.filter((i) => i.status === 'WARNING').length,
        totalLimit: budgetProgress.summary.totalLimit,
        totalSpent: budgetProgress.summary.totalSpent,
      },
      debtOutstanding: outstanding('DEBT'),
      receivableOutstanding: outstanding('RECEIVABLE'),
    };
  }
}
