import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { SavingGoal } from '@prisma/client';
import { PrismaService } from '../../database/prisma.service';
import { dec, round2, toNumber } from '../../common/utils/money.util';
import { parseDateOnly } from '../../common/utils/period.util';
import { AllocateGoalDto, CreateGoalDto, UpdateGoalDto } from './dto/goal.dto';

function withProgress(goal: SavingGoal) {
  const target = toNumber(goal.targetAmount);
  const current = toNumber(goal.currentAmount);
  return {
    ...goal,
    progressPercent: target > 0 ? round2(Math.min(100, (current / target) * 100)) : 0,
    remainingAmount: round2(Math.max(0, target - current)),
    isAchieved: current >= target,
  };
}

@Injectable()
export class GoalsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string) {
    const goals = await this.prisma.savingGoal.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
    });
    return goals.map(withProgress);
  }

  async create(userId: string, dto: CreateGoalDto) {
    const goal = await this.prisma.savingGoal.create({
      data: {
        userId,
        name: dto.name.trim(),
        targetAmount: dto.targetAmount,
        deadline: dto.deadline ? parseDateOnly(dto.deadline) : null,
        icon: dto.icon,
      },
    });
    return withProgress(goal);
  }

  async update(userId: string, id: string, dto: UpdateGoalDto) {
    await this.findOwned(userId, id);
    const goal = await this.prisma.savingGoal.update({
      where: { id },
      data: {
        name: dto.name?.trim(),
        targetAmount: dto.targetAmount,
        deadline: dto.deadline ? parseDateOnly(dto.deadline) : undefined,
        icon: dto.icon,
      },
    });
    return withProgress(goal);
  }

  /** Alokasikan dana dari dompet ke target tabungan, atomik. */
  async allocate(userId: string, id: string, dto: AllocateGoalDto) {
    return this.prisma.$transaction(async (tx) => {
      const goal = await tx.savingGoal.findFirst({ where: { id, userId } });
      if (!goal) throw new NotFoundException('Target tabungan tidak ditemukan');

      const wallet = await tx.wallet.findFirst({ where: { id: dto.walletId, userId } });
      if (!wallet) throw new BadRequestException('Dompet tidak ditemukan');

      const amount = dec(dto.amount);
      const debited = await tx.wallet.update({
        where: { id: wallet.id },
        data: { balance: { decrement: amount } },
      });
      if (debited.balance.isNegative()) {
        throw new BadRequestException(`Saldo dompet "${wallet.name}" tidak cukup`);
      }

      const updated = await tx.savingGoal.update({
        where: { id },
        data: { currentAmount: { increment: amount } },
      });
      return { goal: withProgress(updated), wallet: debited };
    });
  }

  async remove(userId: string, id: string, refundWalletId?: string) {
    return this.prisma.$transaction(async (tx) => {
      const goal = await tx.savingGoal.findFirst({ where: { id, userId } });
      if (!goal) throw new NotFoundException('Target tabungan tidak ditemukan');

      if (goal.currentAmount.greaterThan(0)) {
        if (!refundWalletId) {
          throw new BadRequestException(
            'Target masih berisi dana. Sertakan refundWalletId untuk mengembalikan dana ke dompet.',
          );
        }
        const wallet = await tx.wallet.findFirst({ where: { id: refundWalletId, userId } });
        if (!wallet) throw new BadRequestException('Dompet pengembalian tidak ditemukan');
        await tx.wallet.update({
          where: { id: wallet.id },
          data: { balance: { increment: goal.currentAmount } },
        });
      }
      await tx.savingGoal.delete({ where: { id } });
      return { id, deleted: true };
    });
  }

  private async findOwned(userId: string, id: string) {
    const goal = await this.prisma.savingGoal.findFirst({ where: { id, userId } });
    if (!goal) throw new NotFoundException('Target tabungan tidak ditemukan');
    return goal;
  }
}
