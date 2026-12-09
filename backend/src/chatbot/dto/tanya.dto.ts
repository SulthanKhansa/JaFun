import { IsNotEmpty, IsString, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class TanyaDto {
  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(2000)
  pesan: string;
}
