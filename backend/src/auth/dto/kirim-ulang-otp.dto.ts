import { IsEmail, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class KirimUlangOtpDto {
  @Trim()
  @IsEmail()
  @MaxLength(100)
  email: string;
}
