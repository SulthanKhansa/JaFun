import { IsNotEmpty, IsString, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class LoginSiswaDto {
  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(30)
  nisn: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(72)
  password: string;
}
