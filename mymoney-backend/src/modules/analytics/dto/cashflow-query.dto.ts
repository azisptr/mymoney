import { IsDateString, IsIn, IsOptional } from 'class-validator';

export class CashflowQueryDto {
  /** Default: awal siklus gajian berjalan. Format YYYY-MM-DD (tanggal lokal bisnis). */
  @IsOptional()
  @IsDateString()
  startDate?: string;

  /** Inklusif. Default: akhir siklus gajian berjalan. */
  @IsOptional()
  @IsDateString()
  endDate?: string;

  @IsOptional()
  @IsIn(['daily', 'monthly'])
  granularity?: 'daily' | 'monthly';
}
