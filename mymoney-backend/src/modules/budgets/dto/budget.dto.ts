import { Type } from 'class-transformer';
import { IsInt, IsNumber, IsOptional, IsPositive, IsUUID, Max, Min } from 'class-validator';

export class UpsertBudgetDto {
  @IsUUID()
  categoryId: string;

  @IsNumber({ maxDecimalPlaces: 2 })
  @IsPositive()
  amountLimit: number;

  /** Default: bulan berjalan. */
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(12)
  month?: number;

  @IsOptional()
  @IsInt()
  @Min(2024)
  year?: number;
}

export class UpdateBudgetDto {
  @IsNumber({ maxDecimalPlaces: 2 })
  @IsPositive()
  amountLimit: number;
}

export class BudgetQueryDto {
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(12)
  month?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(2024)
  year?: number;
}
