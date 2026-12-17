import { IsNotEmpty, IsString, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class BuatKelasDto {
  @Trim()
  @IsString()
  @IsNotEmpty({ message: 'Nama kelas wajib diisi' })
  @MaxLength(60)
  nama: string;
}
