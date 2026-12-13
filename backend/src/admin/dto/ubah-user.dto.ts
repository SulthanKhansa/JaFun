import { IsBoolean, IsEnum, IsOptional, IsString, MaxLength } from 'class-validator';
import { Role } from '@prisma/client';
import { Trim } from '../../common/decorators/trim.decorator';

export class UbahUserDto {
  @IsOptional()
  @Trim()
  @IsString()
  @MaxLength(100)
  nama?: string;

  @IsOptional()
  @IsEnum(Role)
  role?: Role;

  @IsOptional()
  @Trim()
  @IsString()
  @MaxLength(50)
  kelas?: string;

  @IsOptional()
  @Trim()
  @IsString()
  @MaxLength(100)
  sekolah?: string;

  @IsOptional()
  @IsBoolean()
  emailVerified?: boolean;
}
