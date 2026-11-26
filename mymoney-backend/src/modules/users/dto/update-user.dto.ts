import { IsInt, IsOptional, IsString, Length, Max, MaxLength, Min } from 'class-validator';

export class UpdateUserDto {
  @IsOptional()
  @IsString()
  @MaxLength(120)
  fullName?: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(31)
  paydayDate?: number;

  @IsOptional()
  @IsString()
  @Length(3, 3)
  currencyCode?: string;

  @IsOptional()
  @IsString()
  fcmToken?: string;
}
