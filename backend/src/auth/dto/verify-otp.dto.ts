import { IsEmail, IsNotEmpty, IsString, Length, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class VerifyOtpDto {
  @Trim()
  @IsEmail()
  @MaxLength(100)
  email: string;

  @Trim()
  @IsString()
  @IsNotEmpty()
  @Length(6, 6, { message: 'Kode verifikasi harus 6 angka' })
  kode: string;
}
