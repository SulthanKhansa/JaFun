import { IsNotEmpty, IsOptional, IsString, MaxLength } from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

/**
 * Data profil siswa yang bisa dilengkapi sendiri (mis. akun hasil login Google).
 * Email dan kata sandi tidak diubah lewat endpoint ini.
 */
export class UpdateProfilDto {
  @Trim()
  @IsOptional()
  @IsString()
  @IsNotEmpty({ message: 'Nama tidak boleh kosong' })
  @MaxLength(100)
  nama?: string;

  @Trim()
  @IsOptional()
  @IsString()
  @IsNotEmpty({ message: 'Sekolah tidak boleh kosong' })
  @MaxLength(100)
  sekolah?: string;

  @Trim()
  @IsOptional()
  @IsString()
  @IsNotEmpty({ message: 'Kelas tidak boleh kosong' })
  @MaxLength(50)
  kelas?: string;

  @Trim()
  @IsOptional()
  @IsString()
  @IsNotEmpty({ message: 'NISN tidak boleh kosong' })
  @MaxLength(30)
  nisn?: string;
}
