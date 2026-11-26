import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { RecurringBill } from '@prisma/client';
import { PrismaService } from '../../database/prisma.service';
import {
  addBillingCycle,
  localDateOnly,
  parseDateOnly,
} from '../../common/utils/period.util';
import {
  applyLedgerEffect,
  TRANSACTION_INCLUDE,
  validateTransactionRefs,
} from '../transactions/ledger.util';
import {
  CreateRecurringBillDto,
  PayRecurringBillDto,
  UpdateRecurringBillDto,
} from './dto/recurring-bill.dto';

const DAY_MS = 86_400_000;

function withDueInfo(bill: RecurringBill) {
  const today = localDateOnly(new Date());
  const dueInDays = Math.round((bill.nextDueDate.getTime() - today.getTime()) / DAY_MS);
  return {
    ...bill,
    dueInDays,
    isOverdue: dueInDays < 0,
    isReminderDue: bill.isActive && dueInDays <= bill.remindDaysBefore,
  };
}

@Injectable()
export class RecurringBillsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string) {
    const bills = await this.prisma.recurringBill.findMany({
      where: { userId },
      include: {
        category: { select: { id: true, name: true, icon: true, colorHex: true } },
        wallet: { select: { id: true, name: true } },
      },
      orderBy: [{ isActive: 'desc' }, { nextDueDate: 'asc' }],
    });
    return bills.map((bill) => ({ ...withDueInfo(bill), category: bill.category, wallet: bill.wallet }));
  }

  async create(userId: string, dto: CreateRecurringBillDto) {
    await this.validateRefs(userId, dto.categoryId, dto.walletId);
    const bill = await this.prisma.recurringBill.create({
      data: {
        userId,
        name: dto.name.trim(),
        amount: dto.amount,
        cycle: dto.cycle ?? 'MONTHLY',
        nextDueDate: parseDateOnly(dto.nextDueDate),
        remindDaysBefore: dto.remindDaysBefore ?? 3,
        categoryId: dto.categoryId ?? null,
        walletId: dto.walletId ?? null,
      },
    });
    return withDueInfo(bill);
  }

  async update(userId: string, id: string, dto: UpdateRecurringBillDto) {
    await this.findOwned(userId, id);
    await this.validateRefs(userId, dto.categoryId, dto.walletId);
    const bill = await this.prisma.recurringBill.update({
      where: { id },
      data: {
        name: dto.name?.trim(),
        amount: dto.amount,
        cycle: dto.cycle,
        nextDueDate: dto.nextDueDate ? parseDateOnly(dto.nextDueDate) : undefined,
        remindDaysBefore: dto.remindDaysBefore,
        categoryId: dto.categoryId,
        walletId: dto.walletId,
        isActive: dto.isActive,
      },
    });
    return withDueInfo(bill);
  }

  async remove(userId: string, id: string) {
    await this.findOwned(userId, id);
    await this.prisma.recurringBill.delete({ where: { id } });
    return { id, deleted: true };
  }

  /**
   * Tandai lunas: mencatat transaksi EXPENSE, memotong saldo dompet, dan memajukan
   * tanggal jatuh tempo satu siklus. Seluruhnya atomik.
   */
  async markPaid(userId: string, id: string, dto: PayRecurringBillDto) {
    return this.prisma.$transaction(async (tx) => {
      const bill = await tx.recurringBill.findFirst({ where: { id, userId } });
      if (!bill) throw new NotFoundException('Tagihan tidak ditemukan');
      if (!bill.isActive) throw new BadRequestException('Tagihan sudah tidak aktif');

      const walletId = dto.walletId ?? bill.walletId;
      if (!walletId) {
        throw new BadRequestException('Pilih dompet pembayar terlebih dahulu');
      }

      await validateTransactionRefs(tx, {
        userId,
        type: 'EXPENSE',
        walletId,
        categoryId: bill.categoryId,
      });

      const transaction = await tx.transaction.create({
        data: {
          userId,
          type: 'EXPENSE',
          amount: bill.amount,
          walletId,
          categoryId: bill.categoryId,
          transactionDate: dto.paidDate ? new Date(dto.paidDate) : new Date(),
          note: `Tagihan: ${bill.name}`,
        },
        include: TRANSACTION_INCLUDE,
      });
      await applyLedgerEffect(
        tx,
        { type: 'EXPENSE', walletId, targetWalletId: null, amount: bill.amount },
        1,
      );

      const updated = await tx.recurringBill.update({
        where: { id },
        data: { nextDueDate: addBillingCycle(bill.nextDueDate, bill.cycle) },
      });
      return { bill: withDueInfo(updated), transaction };
    });
  }

  private async validateRefs(userId: string, categoryId?: string, walletId?: string) {
    if (categoryId) {
      const category = await this.prisma.category.findFirst({
        where: { id: categoryId, OR: [{ userId: null }, { userId }] },
      });
      if (!category) throw new BadRequestException('Kategori tidak ditemukan');
      if (category.type !== 'EXPENSE') {
        throw new BadRequestException('Kategori tagihan harus bertipe pengeluaran');
      }
    }
    if (walletId) {
      const wallet = await this.prisma.wallet.findFirst({ where: { id: walletId, userId } });
      if (!wallet) throw new BadRequestException('Dompet tidak ditemukan');
    }
  }

  private async findOwned(userId: string, id: string) {
    const bill = await this.prisma.recurringBill.findFirst({ where: { id, userId } });
    if (!bill) throw new NotFoundException('Tagihan tidak ditemukan');
    return bill;
  }
}
