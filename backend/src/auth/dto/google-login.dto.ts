import {
  IsIn,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';

export class GoogleLoginDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(4096)
  idToken: string;

  /** Peran yang dipilih di layar masuk. Default SISWA untuk klien lama. */
  @IsOptional()
  @IsIn(['SISWA', 'GURU'])
  peran?: 'SISWA' | 'GURU';
}
