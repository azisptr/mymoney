import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';
import { round2, toNumber } from '../../common/utils/money.util';
import { currentYearMonth, getMonthRange, periodLabel } from '../../common/utils/period.util';
import { BudgetQueryDto, UpdateBudgetDto, UpsertBudgetDto } from './dto/budget.dto';

export type BudgetStatus = 'SAFE' | 'WARNING' | 'EXCEEDED';

/** SAFE < 75%, WARNING 75-99%, EXCEEDED >= 100%. */
export function budgetStatus(percentUsed: number): BudgetStatus {
  if (percentUsed >= 100) return 'EXCEEDED';
  if (percentUsed >= 75) return 'WARNING';
  return 'SAFE';
}

const CATEGORY_SELECT = { id: true, name: true, type: true, icon: true, colorHex: true } as const;

@Injectable()
export class BudgetsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Progres anggaran satu bulan: batas, realisasi pengeluaran, sisa, persentase, status. */
  async getProgress(userId: string, query: BudgetQueryDto) {
    const now = currentYearMonth();
    const month = query.month ?? now.month;
    const year = query.year ?? now.year;
    const { start, end } = getMonthRange(year, month);

    const budgets = await this.prisma.budget.findMany({
      where: { userId, periodMonth: month, periodYear: year },
      include: { category: { select: CATEGORY_SELECT } },
      orderBy: { createdAt: 'asc' },
    });

    const spentRows = budgets.length
      ? await this.prisma.transaction.groupBy({
          by: ['categoryId'],
          where: {
            userId,
            type: 'EXPENSE',
            categoryId: { in: budgets.map((b) => b.categoryId) },
            transactionDate: { gte: start, lt: end },
          },
          _sum: { amount: true },
        })
      : [];
    const spentByCategory = new Map(
      spentRows.map((row) => [row.categoryId as string, toNumber(row._sum.amount)]),
    );

    const items = budgets.map((b) => {
      const limit = toNumber(b.amountLimit);
      const spent = spentByCategory.get(b.categoryId) ?? 0;
      const percentUsed = round2((spent / limit) * 100);
      return {
        id: b.id,
        categoryId: b.categoryId,
        category: b.category,
        amountLimit: limit,
        spent,
        remaining: round2(limit - spent),
        percentUsed,
        status: budgetStatus(percentUsed),
        periodMonth: b.periodMonth,
        periodYear: b.periodYear,
      };
    });

    const totalLimit = round2(items.reduce((s, i) => s + i.amountLimit, 0));
    const totalSpent = round2(items.reduce((s, i) => s + i.spent, 0));
    const percentUsed = totalLimit > 0 ? round2((totalSpent / totalLimit) * 100) : 0;

    return {
      period: { month, year, label: periodLabel(year, month) },
      summary: {
        totalLimit,
        totalSpent,
        remaining: round2(totalLimit - totalSpent),
        percentUsed,
        status: budgetStatus(percentUsed),
      },
      items,
    };
  }

  /** Set atau perbarui batas anggaran kategori pada suatu bulan (upsert). */
  async upsert(userId: string, dto: UpsertBudgetDto) {
    const category = await this.prisma.category.findFirst({
      where: { id: dto.categoryId, OR: [{ userId: null }, { userId }] },
    });
    if (!category) throw new NotFoundException('Kategori tidak ditemukan');
    if (category.type !== 'EXPENSE') {
      throw new BadRequestException('Anggaran hanya bisa ditetapkan untuk kategori pengeluaran');
    }

    const now = currentYearMonth();
    const month = dto.month ?? now.month;
    const year = dto.year ?? now.year;

    return this.prisma.budget.upsert({
      where: {
        userId_categoryId_periodMonth_periodYear: {
          userId,
          categoryId: dto.categoryId,
          periodMonth: month,
          periodYear: year,
        },
      },
      create: {
        userId,
        categoryId: dto.categoryId,
        amountLimit: dto.amountLimit,
        periodMonth: month,
        periodYear: year,
      },
      update: { amountLimit: dto.amountLimit },
      include: { category: { select: CATEGORY_SELECT } },
    });
  }

  async update(userId: string, id: string, dto: UpdateBudgetDto) {
    await this.findOwned(userId, id);
    return this.prisma.budget.update({
      where: { id },
      data: { amountLimit: dto.amountLimit },
      include: { category: { select: CATEGORY_SELECT } },
    });
  }

  async remove(userId: string, id: string) {
    await this.findOwned(userId, id);
    await this.prisma.budget.delete({ where: { id } });
    return { id, deleted: true };
  }

  private async findOwned(userId: string, id: string) {
    const budget = await this.prisma.budget.findFirst({ where: { id, userId } });
    if (!budget) throw new NotFoundException('Anggaran tidak ditemukan');
    return budget;
  }
}
