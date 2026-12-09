import {
  IsEmail,
  IsNotEmpty,
  IsString,
  MaxLength,
  MinLength,
} from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class RegisterGuruDto {
  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  nama: string;

  @Trim()
  @IsEmail()
  @MaxLength(100)
  email: string;

  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  sekolah: string;

  @IsString()
  @MinLength(8)
  @MaxLength(72)
  password: string;
}
