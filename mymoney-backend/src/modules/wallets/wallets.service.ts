import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../database/prisma.service';
import { CreateWalletDto, UpdateWalletDto } from './dto/wallet.dto';

@Injectable()
export class WalletsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string) {
    const wallets = await this.prisma.wallet.findMany({
      where: { userId },
      orderBy: { createdAt: 'asc' },
    });
    const netWorth = wallets
      .filter((w) => w.isIncludedInNetWorth)
      .reduce((sum, w) => sum.plus(w.balance), new Prisma.Decimal(0));
    return { netWorth, wallets };
  }

  create(userId: string, dto: CreateWalletDto) {
    return this.prisma.wallet.create({
      data: {
        userId,
        name: dto.name.trim(),
        type: dto.type ?? 'BANK',
        balance: dto.balance ?? 0,
        icon: dto.icon,
        colorHex: dto.colorHex,
        isIncludedInNetWorth: dto.isIncludedInNetWorth ?? true,
      },
    });
  }

  async findOwned(userId: string, id: string) {
    const wallet = await this.prisma.wallet.findFirst({ where: { id, userId } });
    if (!wallet) throw new NotFoundException('Dompet tidak ditemukan');
    return wallet;
  }

  async update(userId: string, id: string, dto: UpdateWalletDto) {
    await this.findOwned(userId, id);
    return this.prisma.wallet.update({
      where: { id },
      data: {
        name: dto.name?.trim(),
        type: dto.type,
        icon: dto.icon,
        colorHex: dto.colorHex,
        isIncludedInNetWorth: dto.isIncludedInNetWorth,
      },
    });
  }

  async remove(userId: string, id: string) {
    const wallet = await this.findOwned(userId, id);
    if (!wallet.balance.isZero()) {
      throw new BadRequestException('Dompet hanya bisa dihapus jika saldonya kosong (Rp 0)');
    }
    const [txCount, debtPaymentCount] = await Promise.all([
      this.prisma.transaction.count({
        where: { OR: [{ walletId: id }, { targetWalletId: id }] },
      }),
      this.prisma.debtPayment.count({ where: { walletId: id } }),
    ]);
    if (txCount > 0 || debtPaymentCount > 0) {
      throw new BadRequestException(
        'Dompet masih memiliki riwayat transaksi sehingga tidak bisa dihapus',
      );
    }
    await this.prisma.wallet.delete({ where: { id } });
    return { id, deleted: true };
  }
}
