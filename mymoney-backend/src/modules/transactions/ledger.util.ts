import { BadRequestException } from '@nestjs/common';
import { Prisma, TransactionType } from '@prisma/client';

export type Tx = Prisma.TransactionClient;

export interface LedgerEntry {
  type: TransactionType;
  walletId: string;
  targetWalletId: string | null;
  amount: Prisma.Decimal;
}

/**
 * Terapkan (direction = 1) atau batalkan (direction = -1) efek sebuah transaksi pada saldo dompet.
 * Wajib dipanggil di dalam prisma.$transaction agar mutasi saldo atomik.
 *
 *  - INCOME   : dompet sumber  +amount
 *  - EXPENSE  : dompet sumber  -amount
 *  - TRANSFER : dompet sumber  -amount, dompet tujuan +amount
 *
 * Transfer ditolak (dan seluruh transaksi di-rollback) bila saldo dompet sumber tidak cukup.
 */
export async function applyLedgerEffect(
  tx: Tx,
  entry: LedgerEntry,
  direction: 1 | -1,
): Promise<void> {
  const delta = entry.amount.mul(direction);

  switch (entry.type) {
    case 'INCOME':
      await tx.wallet.update({
        where: { id: entry.walletId },
        data: { balance: { increment: delta } },
      });
      return;
    case 'EXPENSE':
      await tx.wallet.update({
        where: { id: entry.walletId },
        data: { balance: { decrement: delta } },
      });
      return;
    case 'TRANSFER': {
      if (!entry.targetWalletId) {
        throw new BadRequestException('Dompet tujuan wajib diisi untuk transfer');
      }
      const source = await tx.wallet.update({
        where: { id: entry.walletId },
        data: { balance: { decrement: delta } },
      });
      await tx.wallet.update({
        where: { id: entry.targetWalletId },
        data: { balance: { increment: delta } },
      });
      if (direction === 1 && source.balance.isNegative()) {
        throw new BadRequestException(`Saldo dompet "${source.name}" tidak cukup untuk transfer`);
      }
      return;
    }
  }
}

export interface RefValidationInput {
  userId: string;
  type: TransactionType;
  walletId: string;
  targetWalletId?: string | null;
  categoryId?: string | null;
}

/** Validasi kepemilikan dompet/kategori serta konsistensi tipe transaksi. */
export async function validateTransactionRefs(
  tx: Tx | Prisma.TransactionClient,
  input: RefValidationInput,
): Promise<void> {
  const { userId, type, walletId, targetWalletId, categoryId } = input;

  if (type === 'TRANSFER') {
    if (!targetWalletId) {
      throw new BadRequestException('Dompet tujuan wajib diisi untuk transfer');
    }
    if (targetWalletId === walletId) {
      throw new BadRequestException('Dompet asal dan tujuan tidak boleh sama');
    }
    if (categoryId) {
      throw new BadRequestException('Transfer tidak memiliki kategori');
    }
  } else if (targetWalletId) {
    throw new BadRequestException('Dompet tujuan hanya berlaku untuk transfer');
  }

  const walletIds = type === 'TRANSFER' ? [walletId, targetWalletId as string] : [walletId];
  const owned = await tx.wallet.count({ where: { userId, id: { in: walletIds } } });
  if (owned !== walletIds.length) {
    throw new BadRequestException('Dompet tidak ditemukan');
  }

  if (categoryId) {
    const category = await tx.category.findFirst({
      where: { id: categoryId, OR: [{ userId: null }, { userId }] },
    });
    if (!category) {
      throw new BadRequestException('Kategori tidak ditemukan');
    }
    if (category.type !== type) {
      throw new BadRequestException(
        `Kategori "${category.name}" bertipe ${category.type}, tidak cocok dengan transaksi ${type}`,
      );
    }
  }
}

export const TRANSACTION_INCLUDE = {
  category: { select: { id: true, name: true, type: true, icon: true, colorHex: true } },
  wallet: { select: { id: true, name: true, type: true, icon: true, colorHex: true } },
  targetWallet: { select: { id: true, name: true, type: true, icon: true, colorHex: true } },
} as const;
