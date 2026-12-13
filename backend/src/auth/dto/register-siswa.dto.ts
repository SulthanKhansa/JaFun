import {
  IsEmail,
  IsNotEmpty,
  IsString,
  MaxLength,
  MinLength,
} from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class RegisterSiswaDto {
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
  @MaxLength(30)
  nisn: string;

  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(50)
  kelas: string;

  @IsString()
  @MinLength(6)
  @MaxLength(72)
  password: string;
}
