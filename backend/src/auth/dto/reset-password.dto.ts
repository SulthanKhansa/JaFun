import {
  IsEmail,
  IsString,
  Length,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class ResetPasswordDto {
  @Trim()
  @IsEmail({}, { message: 'Format email tidak valid' })
  @MaxLength(100)
  email: string;

  @Trim()
  @IsString()
  @Length(6, 6, { message: 'Kode reset harus 6 digit angka' })
  @Matches(/^\d{6}$/, { message: 'Kode reset harus 6 digit angka' })
  kode: string;

  @IsString()
  @MinLength(6, { message: 'Kata sandi minimal 6 karakter' })
  @MaxLength(72, { message: 'Kata sandi maksimal 72 karakter' })
  passwordBaru: string;
}
