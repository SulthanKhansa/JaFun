import { IsEmail, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class LupaPasswordDto {
  @Trim()
  @IsEmail({}, { message: 'Format email tidak valid' })
  @MaxLength(100)
  email: string;
}
