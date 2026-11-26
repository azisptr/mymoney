import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { DebtReceivable, DebtStatus, Prisma } from '@prisma/client';
import { PrismaService } from '../../database/prisma.service';
import { dec, round2, toNumber } from '../../common/utils/money.util';
import { parseDateOnly } from '../../common/utils/period.util';
import {
  CreateDebtDto,
  CreateDebtPaymentDto,
  ListDebtsQueryDto,
  UpdateDebtDto,
} from './dto/debt.dto';

export function resolveDebtStatus(paid: Prisma.Decimal, total: Prisma.Decimal): DebtStatus {
  if (paid.greaterThanOrEqualTo(total)) return 'PAID';
  if (paid.greaterThan(0)) return 'PARTIAL';
  return 'OPEN';
}

function withRemaining(debt: DebtReceivable) {
  const total = toNumber(debt.totalAmount);
  const paid = toNumber(debt.paidAmount);
  return { ...debt, remainingAmount: round2(Math.max(0, total - paid)) };
}

@Injectable()
export class DebtsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string, query: ListDebtsQueryDto) {
    const debts = await this.prisma.debtReceivable.findMany({
      where: { userId, type: query.type, status: query.status },
      orderBy: [{ status: 'asc' }, { dueDate: { sort: 'asc', nulls: 'last' } }, { createdAt: 'desc' }],
    });

    // Ringkasan hanya dari yang belum lunas.
    const open = debts.filter((d) => d.status !== 'PAID');
    const sumRemaining = (type: 'DEBT' | 'RECEIVABLE') =>
      round2(
        open
          .filter((d) => d.type === type)
          .reduce((s, d) => s + toNumber(d.totalAmount) - toNumber(d.paidAmount), 0),
      );

    return {
      summary: {
        totalDebt: sumRemaining('DEBT'),
        totalReceivable: sumRemaining('RECEIVABLE'),
      },
      items: debts.map(withRemaining),
    };
  }

  async findOne(userId: string, id: string) {
    const debt = await this.prisma.debtReceivable.findFirst({
      where: { id, userId },
      include: {
        payments: {
          orderBy: { paymentDate: 'desc' },
          include: { wallet: { select: { id: true, name: true } } },
        },
      },
    });
    if (!debt) throw new NotFoundException('Data utang/piutang tidak ditemukan');
    return withRemaining(debt) as ReturnType<typeof withRemaining> & { payments: typeof debt.payments };
  }

  async create(userId: string, dto: CreateDebtDto) {
    const debt = await this.prisma.debtReceivable.create({
      data: {
        userId,
        personName: dto.personName.trim(),
        personPhone: dto.personPhone?.trim() || null,
        type: dto.type,
        totalAmount: dto.totalAmount,
        dueDate: dto.dueDate ? parseDateOnly(dto.dueDate) : null,
        note: dto.note?.trim() || null,
      },
    });
    return withRemaining(debt);
  }

  async update(userId: string, id: string, dto: UpdateDebtDto) {
    const existing = await this.prisma.debtReceivable.findFirst({ where: { id, userId } });
    if (!existing) throw new NotFoundException('Data utang/piutang tidak ditemukan');

    const total = dto.totalAmount !== undefined ? dec(dto.totalAmount) : existing.totalAmount;
    if (total.lessThan(existing.paidAmount)) {
      throw new BadRequestException('Total tidak boleh lebih kecil dari jumlah yang sudah dibayar');
    }

    const debt = await this.prisma.debtReceivable.update({
      where: { id },
      data: {
        personName: dto.personName?.trim(),
        personPhone: dto.personPhone?.trim(),
        totalAmount: total,
        dueDate: dto.dueDate ? parseDateOnly(dto.dueDate) : undefined,
        note: dto.note?.trim(),
        status: resolveDebtStatus(existing.paidAmount, total),
      },
    });
    return withRemaining(debt);
  }

  async remove(userId: string, id: string) {
    const debt = await this.prisma.debtReceivable.findFirst({
      where: { id, userId },
      include: { _count: { select: { payments: true } } },
    });
    if (!debt) throw new NotFoundException('Data utang/piutang tidak ditemukan');
    if (debt._count.payments > 0) {
      throw new BadRequestException(
        'Data yang sudah memiliki riwayat pembayaran tidak dapat dihapus karena memengaruhi saldo dompet',
      );
    }
    await this.prisma.debtReceivable.delete({ where: { id } });
    return { id, deleted: true };
  }

  /**
   * Catat cicilan. DEBT (saya berutang): saldo dompet berkurang.
   * RECEIVABLE (orang lain berutang): saldo dompet bertambah.
   * Pembayaran ini bukan transaksi pemasukan/pengeluaran sehingga tidak masuk statistik arus kas.
   */
  async addPayment(userId: string, id: string, dto: CreateDebtPaymentDto) {
    return this.prisma.$transaction(async (tx) => {
      const debt = await tx.debtReceivable.findFirst({ where: { id, userId } });
      if (!debt) throw new NotFoundException('Data utang/piutang tidak ditemukan');
      if (debt.status === 'PAID') {
        throw new BadRequestException('Utang/piutang ini sudah lunas');
      }

      const amount = dec(dto.amount);
      const remaining = debt.totalAmount.minus(debt.paidAmount);
      if (amount.greaterThan(remaining)) {
        throw new BadRequestException(
          `Jumlah melebihi sisa tagihan (sisa Rp ${remaining.toFixed(0)})`,
        );
      }

      const wallet = await tx.wallet.findFirst({ where: { id: dto.walletId, userId } });
      if (!wallet) throw new BadRequestException('Dompet tidak ditemukan');

      const updatedWallet = await tx.wallet.update({
        where: { id: wallet.id },
        data:
          debt.type === 'DEBT'
            ? { balance: { decrement: amount } }
            : { balance: { increment: amount } },
      });
      if (debt.type === 'DEBT' && updatedWallet.balance.isNegative()) {
        throw new BadRequestException(`Saldo dompet "${wallet.name}" tidak cukup`);
      }

      const payment = await tx.debtPayment.create({
        data: {
          debtId: debt.id,
          walletId: wallet.id,
          amount,
          paymentDate: dto.paymentDate ? new Date(dto.paymentDate) : new Date(),
          note: dto.note?.trim() || null,
        },
      });

      const newPaid = debt.paidAmount.plus(amount);
      // Optimistic lock: tolak bila ada pembayaran lain yang menyela.
      const result = await tx.debtReceivable.updateMany({
        where: { id: debt.id, paidAmount: debt.paidAmount },
        data: { paidAmount: newPaid, status: resolveDebtStatus(newPaid, debt.totalAmount) },
      });
      if (result.count === 0) {
        throw new ConflictException('Data berubah saat diproses. Silakan coba lagi.');
      }

      const refreshed = await tx.debtReceivable.findUniqueOrThrow({ where: { id: debt.id } });
      return { debt: withRemaining(refreshed), payment, wallet: updatedWallet };
    });
  }
}
