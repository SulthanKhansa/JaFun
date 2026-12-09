import { IsOptional, IsString, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class DaftarSiswaQueryDto {
  @Trim()
  @IsOptional()
  @IsString()
  @MaxLength(50)
  kelas?: string;
}
