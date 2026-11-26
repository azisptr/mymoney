import { Prisma } from '@prisma/client';

export type MoneyInput = Prisma.Decimal | number | string;

export function dec(value: MoneyInput | null | undefined): Prisma.Decimal {
  return new Prisma.Decimal(value ?? 0);
}

export function toNumber(value: MoneyInput | null | undefined): number {
  return dec(value).toNumber();
}

/** Pembulatan 2 desimal untuk angka hasil kalkulasi float. */
export function round2(value: number): number {
  return Math.round((value + Number.EPSILON) * 100) / 100;
}
