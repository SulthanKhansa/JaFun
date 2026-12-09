import {
  Controller,
  Get,
  Param,
  Query,
  UseGuards,
} from '@nestjs/common';
import { Role } from '@prisma/client';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { DaftarSiswaQueryDto } from './dto/daftar-siswa-query.dto';
import { GuruService } from './guru.service';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.GURU)
@Controller('guru')
export class GuruController {
  constructor(private readonly guruService: GuruService) {}

  @Get('siswa')
  daftarSiswa(@Query() query: DaftarSiswaQueryDto) {
    return this.guruService.daftarSiswa(query.kelas);
  }

  @Get('siswa/:id')
  detailSiswa(@Param('id') id: string) {
    return this.guruService.detailSiswa(id);
  }

  @Get('kelas')
  daftarKelas() {
    return this.guruService.daftarKelas();
  }

  @Get('ringkasan')
  ringkasan() {
    return this.guruService.ringkasan();
  }
}
