import { BillingCycle } from '@prisma/client';

const DAY_MS = 86_400_000;

export function tzOffsetMinutes(): number {
  const raw = Number(process.env.APP_TZ_OFFSET_MINUTES ?? 420);
  return Number.isFinite(raw) ? raw : 420;
}

export function tzName(): string {
  return process.env.APP_TIMEZONE ?? 'Asia/Jakarta';
}

/** Geser instant agar getter UTC mengembalikan komponen waktu lokal bisnis. */
export function toLocal(date: Date): Date {
  return new Date(date.getTime() + tzOffsetMinutes() * 60_000);
}

/** Instant nyata untuk tengah malam lokal pada (tahun, bulan 0-based, hari). */
export function localMidnight(year: number, month0: number, day: number): Date {
  return new Date(Date.UTC(year, month0, day) - tzOffsetMinutes() * 60_000);
}

export function daysInMonth(year: number, month0: number): number {
  return new Date(Date.UTC(year, month0 + 1, 0)).getUTCDate();
}

/** Tanggal lokal (tanpa jam) sebagai Date UTC tengah malam, cocok dengan kolom DATE. */
export function localDateOnly(date: Date): Date {
  const l = toLocal(date);
  return new Date(Date.UTC(l.getUTCFullYear(), l.getUTCMonth(), l.getUTCDate()));
}

export interface PaydayCycle {
  start: Date;
  end: Date;
  daysRemaining: number;
  totalDays: number;
  daysElapsed: number;
}

function paydayInstant(year: number, month0: number, payday: number): Date {
  // month0 boleh di luar 0..11, Date.UTC menormalkan.
  const normalized = new Date(Date.UTC(year, month0, 1));
  const y = normalized.getUTCFullYear();
  const m = normalized.getUTCMonth();
  const day = Math.min(payday, daysInMonth(y, m));
  return localMidnight(y, m, day);
}

/** Siklus gajian berjalan: dari payday terakhir (inklusif) hingga payday berikutnya (eksklusif). */
export function getPaydayCycle(paydayDate: number, now: Date = new Date()): PaydayCycle {
  const local = toLocal(now);
  const y = local.getUTCFullYear();
  const m = local.getUTCMonth();

  const thisMonthPayday = paydayInstant(y, m, paydayDate);
  let start: Date;
  let end: Date;
  if (now.getTime() >= thisMonthPayday.getTime()) {
    start = thisMonthPayday;
    end = paydayInstant(y, m + 1, paydayDate);
  } else {
    start = paydayInstant(y, m - 1, paydayDate);
    end = thisMonthPayday;
  }

  const todayMidnight = localMidnight(y, m, local.getUTCDate());
  const daysRemaining = Math.max(1, Math.round((end.getTime() - todayMidnight.getTime()) / DAY_MS));
  const totalDays = Math.max(1, Math.round((end.getTime() - start.getTime()) / DAY_MS));
  const daysElapsed = Math.min(
    totalDays,
    Math.max(0, Math.round((todayMidnight.getTime() - start.getTime()) / DAY_MS)),
  );
  return { start, end, daysRemaining, totalDays, daysElapsed };
}

export function currentYearMonth(now: Date = new Date()): { year: number; month: number } {
  const l = toLocal(now);
  return { year: l.getUTCFullYear(), month: l.getUTCMonth() + 1 };
}

/** Rentang [start, end) untuk bulan kalender (month 1-12) pada zona waktu bisnis. */
export function getMonthRange(year: number, month: number): { start: Date; end: Date } {
  return {
    start: localMidnight(year, month - 1, 1),
    end: localMidnight(year, month, 1),
  };
}

export function periodLabel(year: number, month: number): string {
  return `${year}-${String(month).padStart(2, '0')}`;
}

/** Majukan tanggal jatuh tempo (kolom DATE, UTC tengah malam) satu siklus. */
export function addBillingCycle(date: Date, cycle: BillingCycle): Date {
  const y = date.getUTCFullYear();
  const m = date.getUTCMonth();
  const d = date.getUTCDate();
  switch (cycle) {
    case 'WEEKLY':
      return new Date(Date.UTC(y, m, d + 7));
    case 'MONTHLY': {
      const target = new Date(Date.UTC(y, m + 1, 1));
      const day = Math.min(d, daysInMonth(target.getUTCFullYear(), target.getUTCMonth()));
      return new Date(Date.UTC(target.getUTCFullYear(), target.getUTCMonth(), day));
    }
    case 'YEARLY': {
      const day = Math.min(d, daysInMonth(y + 1, m));
      return new Date(Date.UTC(y + 1, m, day));
    }
  }
}

/** Parse "YYYY-MM-DD" atau ISO penuh menjadi Date UTC tengah malam (untuk kolom DATE). */
export function parseDateOnly(value: string): Date {
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) {
    throw new Error('Format tanggal tidak valid');
  }
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
}
