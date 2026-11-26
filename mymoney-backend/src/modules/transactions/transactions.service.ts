import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../database/prisma.service';
import { dec } from '../../common/utils/money.util';
import { localMidnight } from '../../common/utils/period.util';
import {
  CreateTransactionDto,
  ListTransactionsQueryDto,
  UpdateTransactionDto,
} from './dto/transaction.dto';
import {
  applyLedgerEffect,
  TRANSACTION_INCLUDE,
  validateTransactionRefs,
} from './ledger.util';

const DATE_ONLY = /^(\d{4})-(\d{2})-(\d{2})$/;

/** "YYYY-MM-DD" dipahami sebagai tanggal lokal bisnis; ISO penuh dipakai apa adanya. */
function parseBoundary(value: string, endOfRange: boolean): { date: Date; inclusive: boolean } {
  const match = DATE_ONLY.exec(value);
  if (match) {
    const [, y, m, d] = match;
    const day = Number(d) + (endOfRange ? 1 : 0);
    return { date: localMidnight(Number(y), Number(m) - 1, day), inclusive: !endOfRange };
  }
  return { date: new Date(value), inclusive: true };
}

@Injectable()
export class TransactionsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string, query: ListTransactionsQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;

    const where: Prisma.TransactionWhereInput = { userId };
    if (query.type) where.type = query.type;
    if (query.categoryId) where.categoryId = query.categoryId;
    if (query.walletId) {
      where.OR = [{ walletId: query.walletId }, { targetWalletId: query.walletId }];
    }
    if (query.search?.trim()) {
      where.note = { contains: query.search.trim(), mode: 'insensitive' };
    }
    if (query.startDate || query.endDate) {
      const range: Prisma.DateTimeFilter = {};
      if (query.startDate) {
        range.gte = parseBoundary(query.startDate, false).date;
      }
      if (query.endDate) {
        const { date, inclusive } = parseBoundary(query.endDate, true);
        if (inclusive) range.lte = date;
        else range.lt = date;
      }
      where.transactionDate = range;
    }

    const [total, items] = await this.prisma.$transaction([
      this.prisma.transaction.count({ where }),
      this.prisma.transaction.findMany({
        where,
        include: TRANSACTION_INCLUDE,
        orderBy: [{ transactionDate: 'desc' }, { createdAt: 'desc' }],
        skip: (page - 1) * limit,
        take: limit,
      }),
    ]);

    return {
      items,
      meta: { page, limit, total, totalPages: Math.max(1, Math.ceil(total / limit)) },
    };
  }

  async findOne(userId: string, id: string) {
    const tx = await this.prisma.transaction.findFirst({
      where: { id, userId },
      include: TRANSACTION_INCLUDE,
    });
    if (!tx) throw new NotFoundException('Transaksi tidak ditemukan');
    return tx;
  }

  async create(userId: string, dto: CreateTransactionDto) {
    return this.prisma.$transaction(async (tx) => {
      await validateTransactionRefs(tx, {
        userId,
        type: dto.type,
        walletId: dto.walletId,
        targetWalletId: dto.targetWalletId,
        categoryId: dto.categoryId,
      });

      const amount = dec(dto.amount);
      const created = await tx.transaction.create({
        data: {
          userId,
          type: dto.type,
          amount,
          walletId: dto.walletId,
          targetWalletId: dto.type === 'TRANSFER' ? dto.targetWalletId : null,
          categoryId: dto.type === 'TRANSFER' ? null : (dto.categoryId ?? null),
          transactionDate: dto.transactionDate ? new Date(dto.transactionDate) : new Date(),
          note: dto.note?.trim() || null,
          attachmentUrl: dto.attachmentUrl ?? null,
          isAiGenerated: dto.isAiGenerated ?? false,
        },
        include: TRANSACTION_INCLUDE,
      });

      await applyLedgerEffect(
        tx,
        {
          type: created.type,
          walletId: created.walletId,
          targetWalletId: created.targetWalletId,
          amount,
        },
        1,
      );
      return created;
    });
  }

  async update(userId: string, id: string, dto: UpdateTransactionDto) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.transaction.findFirst({ where: { id, userId } });
      if (!existing) throw new NotFoundException('Transaksi tidak ditemukan');

      const type = dto.type ?? existing.type;
      const walletId = dto.walletId ?? existing.walletId;
      const amount = dto.amount !== undefined ? dec(dto.amount) : existing.amount;
      const targetWalletId =
        type === 'TRANSFER' ? (dto.targetWalletId ?? existing.targetWalletId) : null;
      const categoryId =
        type === 'TRANSFER'
          ? null
          : (dto.categoryId ?? (existing.type === type ? existing.categoryId : null));

      await validateTransactionRefs(tx, { userId, type, walletId, targetWalletId, categoryId });

      // 1) batalkan efek lama, 2) terapkan efek baru. Semua dalam satu transaksi DB.
      await applyLedgerEffect(
        tx,
        {
          type: existing.type,
          walletId: existing.walletId,
          targetWalletId: existing.targetWalletId,
          amount: existing.amount,
        },
        -1,
      );
      await applyLedgerEffect(tx, { type, walletId, targetWalletId, amount }, 1);

      return tx.transaction.update({
        where: { id },
        data: {
          type,
          amount,
          walletId,
          targetWalletId,
          categoryId,
          transactionDate: dto.transactionDate ? new Date(dto.transactionDate) : undefined,
          note: dto.note !== undefined ? dto.note.trim() || null : undefined,
        },
        include: TRANSACTION_INCLUDE,
      });
    });
  }

  async remove(userId: string, id: string) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.transaction.findFirst({ where: { id, userId } });
      if (!existing) throw new NotFoundException('Transaksi tidak ditemukan');

      await applyLedgerEffect(
        tx,
        {
          type: existing.type,
          walletId: existing.walletId,
          targetWalletId: existing.targetWalletId,
          amount: existing.amount,
        },
        -1,
      );
      await tx.transaction.delete({ where: { id } });
      return { id, deleted: true };
    });
  }
}
