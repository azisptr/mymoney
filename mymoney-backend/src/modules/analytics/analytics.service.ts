import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../database/prisma.service';
import { round2, toNumber } from '../../common/utils/money.util';
import {
  addBillingCycle,
  currentYearMonth,
  getMonthRange,
  getPaydayCycle,
  localDateOnly,
  localMidnight,
  tzName,
} from '../../common/utils/period.util';
import { TRANSACTION_INCLUDE } from '../transactions/ledger.util';
import { CashflowQueryDto } from './dto/cashflow-query.dto';

export interface CategoryBreakdownItem {
  categoryId: string | null;
  name: string;
  icon: string;
  colorHex: string;
  type: 'INCOME' | 'EXPENSE';
  total: number;
  count: number;
  percent: number;
}

const DATE_ONLY = /^(\d{4})-(\d{2})-(\d{2})/;

function parseLocalDate(value: string, plusDays = 0): Date {
  const m = DATE_ONLY.exec(value);
  if (!m) throw new BadRequestException('Format tanggal harus YYYY-MM-DD');
  return localMidnight(Number(m[1]), Number(m[2]) - 1, Number(m[3]) + plusDays);
}

@Injectable()
export class AnalyticsService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Total pemasukan & pengeluaran pada rentang [start, end).
   * TRANSFER dikecualikan, dan pelunasan/cicilan utang tidak pernah masuk tabel transactions,
   * sehingga arus kas tidak terdistorsi.
   */
  async totals(userId: string, start: Date, end: Date) {
    const rows = await this.prisma.transaction.groupBy({
      by: ['type'],
      where: {
        userId,
        type: { in: ['INCOME', 'EXPENSE'] },
        transactionDate: { gte: start, lt: end },
      },
      _sum: { amount: true },
      _count: { _all: true },
    });
    const income = toNumber(rows.find((r) => r.type === 'INCOME')?._sum.amount);
    const expense = toNumber(rows.find((r) => r.type === 'EXPENSE')?._sum.amount);
    const transactionCount = rows.reduce((sum, r) => sum + r._count._all, 0);
    return { income, expense, net: round2(income - expense), transactionCount };
  }

  /** Agregasi SQL: distribusi per kategori (dihitung di PostgreSQL, bukan di aplikasi). */
  async categoryBreakdown(userId: string, start: Date, end: Date): Promise<CategoryBreakdownItem[]> {
    const rows = await this.prisma.$queryRaw<
      Array<{
        categoryId: string | null;
        name: string;
        icon: string;
        colorHex: string;
        type: 'INCOME' | 'EXPENSE';
        total: number;
        count: number;
      }>
    >(Prisma.sql`
      SELECT c.id::text                          AS "categoryId",
             COALESCE(c.name, 'Tanpa Kategori')  AS "name",
             COALESCE(c.icon, 'more_horiz')      AS "icon",
             COALESCE(c.color_hex, '#64748B')    AS "colorHex",
             t.type::text                        AS "type",
             SUM(t.amount)::float8               AS "total",
             COUNT(*)::int                       AS "count"
      FROM transactions t
      LEFT JOIN categories c ON c.id = t.category_id
      WHERE t.user_id = ${userId}::uuid
        AND t.type IN ('INCOME', 'EXPENSE')
        AND t.transaction_date >= ${start}::timestamptz
        AND t.transaction_date <  ${end}::timestamptz
      GROUP BY c.id, c.name, c.icon, c.color_hex, t.type
      ORDER BY "total" DESC
    `);

    const totalByType = { INCOME: 0, EXPENSE: 0 };
    for (const r of rows) totalByType[r.type] += r.total;

    return rows.map((r) => ({
      ...r,
      total: round2(r.total),
      percent: totalByType[r.type] > 0 ? round2((r.total / totalByType[r.type]) * 100) : 0,
    }));
  }

  async dashboard(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, fullName: true, paydayDate: true, currencyCode: true },
    });
    if (!user) throw new NotFoundException('Pengguna tidak ditemukan');

    const now = new Date();
    const cycle = getPaydayCycle(user.paydayDate, now);
    const { year, month } = currentYearMonth(now);

    const [wallets, cashflow, budgetAgg, bills, recentTransactions] = await Promise.all([
      this.prisma.wallet.findMany({ where: { userId }, orderBy: { createdAt: 'asc' } }),
      this.totals(userId, cycle.start, cycle.end),
      this.prisma.budget.aggregate({
        where: { userId, periodMonth: month, periodYear: year },
        _sum: { amountLimit: true },
      }),
      this.prisma.recurringBill.findMany({ where: { userId, isActive: true } }),
      this.prisma.transaction.findMany({
        where: { userId },
        include: TRANSACTION_INCLUDE,
        orderBy: [{ transactionDate: 'desc' }, { createdAt: 'desc' }],
        take: 5,
      }),
    ]);

    const netWorth = round2(
      wallets.filter((w) => w.isIncludedInNetWorth).reduce((s, w) => s + toNumber(w.balance), 0),
    );
    const liquidBalance = round2(
      wallets.filter((w) => w.type !== 'INVESTMENT').reduce((s, w) => s + toNumber(w.balance), 0),
    );

    // Tagihan rutin yang jatuh tempo sebelum payday berikutnya (termasuk yang sudah lewat tempo).
    const paydayDateOnly = localDateOnly(cycle.end);
    let unpaidBills = 0;
    let unpaidBillCount = 0;
    for (const bill of bills) {
      let due = bill.nextDueDate;
      let guard = 0;
      while (due.getTime() < paydayDateOnly.getTime() && guard < 60) {
        unpaidBills += toNumber(bill.amount);
        unpaidBillCount += 1;
        due = addBillingCycle(due, bill.cycle);
        guard += 1;
      }
    }
    unpaidBills = round2(unpaidBills);

    // Safe-to-Spend = (sisa anggaran - tagihan belum lunas) / sisa hari ke payday.
    // Tanpa anggaran kategori, basisnya adalah saldo dompet likuid.
    const totalBudget = toNumber(budgetAgg._sum.amountLimit);
    const hasBudget = totalBudget > 0;
    const basis = hasBudget ? 'BUDGET' : 'LIQUID_BALANCE';
    const availableBeforeBills = hasBudget
      ? Math.max(0, totalBudget - cashflow.expense)
      : Math.max(0, liquidBalance);
    const availableAmount = round2(Math.max(0, availableBeforeBills - unpaidBills));
    const dailyAmount = round2(availableAmount / cycle.daysRemaining);

    return {
      user: { id: user.id, fullName: user.fullName, currencyCode: user.currencyCode },
      netWorth,
      wallets,
      cycle: {
        start: cycle.start,
        end: cycle.end,
        paydayDate: user.paydayDate,
        daysRemaining: cycle.daysRemaining,
        totalDays: cycle.totalDays,
        daysElapsed: cycle.daysElapsed,
        elapsedPercent: round2((cycle.daysElapsed / cycle.totalDays) * 100),
      },
      safeToSpend: {
        dailyAmount,
        basis,
        totalBudget: round2(totalBudget),
        spentInCycle: cashflow.expense,
        liquidBalance,
        unpaidBills,
        unpaidBillCount,
        availableAmount,
        budgetRemainingPercent: hasBudget
          ? round2(Math.min(100, Math.max(0, ((totalBudget - cashflow.expense) / totalBudget) * 100)))
          : null,
      },
      cashflow: {
        income: cashflow.income,
        expense: cashflow.expense,
        net: cashflow.net,
      },
      recentTransactions,
    };
  }

  async cashflow(userId: string, query: CashflowQueryDto) {
    let start: Date;
    let end: Date; // eksklusif

    if (query.startDate || query.endDate) {
      const user = await this.prisma.user.findUnique({
        where: { id: userId },
        select: { paydayDate: true },
      });
      const cycle = getPaydayCycle(user?.paydayDate ?? 1);
      start = query.startDate ? parseLocalDate(query.startDate) : cycle.start;
      end = query.endDate ? parseLocalDate(query.endDate, 1) : cycle.end;
    } else {
      const user = await this.prisma.user.findUnique({
        where: { id: userId },
        select: { paydayDate: true },
      });
      const cycle = getPaydayCycle(user?.paydayDate ?? 1);
      start = cycle.start;
      end = cycle.end;
    }
    if (end.getTime() <= start.getTime()) {
      throw new BadRequestException('endDate harus setelah startDate');
    }

    const granularity = query.granularity ?? 'daily';
    const format = granularity === 'monthly' ? 'YYYY-MM' : 'YYYY-MM-DD';
    const tz = tzName();

    const [series, totals, breakdown] = await Promise.all([
      this.prisma.$queryRaw<Array<{ period: string; income: number; expense: number }>>(Prisma.sql`
        SELECT TO_CHAR(t.transaction_date AT TIME ZONE ${tz}, ${format}) AS "period",
               COALESCE(SUM(t.amount) FILTER (WHERE t.type = 'INCOME'), 0)::float8  AS "income",
               COALESCE(SUM(t.amount) FILTER (WHERE t.type = 'EXPENSE'), 0)::float8 AS "expense"
        FROM transactions t
        WHERE t.user_id = ${userId}::uuid
          AND t.type IN ('INCOME', 'EXPENSE')
          AND t.transaction_date >= ${start}::timestamptz
          AND t.transaction_date <  ${end}::timestamptz
        GROUP BY 1
        ORDER BY 1
      `),
      this.totals(userId, start, end),
      this.categoryBreakdown(userId, start, end),
    ]);

    return {
      range: { start, end, granularity },
      totals: { income: totals.income, expense: totals.expense, net: totals.net },
      series: series.map((s) => ({
        period: s.period,
        income: round2(s.income),
        expense: round2(s.expense),
        net: round2(s.income - s.expense),
      })),
      expenseBreakdown: breakdown.filter((b) => b.type === 'EXPENSE'),
      incomeBreakdown: breakdown.filter((b) => b.type === 'INCOME'),
    };
  }

  monthRange(year: number, month: number) {
    return getMonthRange(year, month);
  }
}
