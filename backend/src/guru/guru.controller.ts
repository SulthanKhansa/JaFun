import {
  Body,
  Controller,
  Get,
  Param,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { Role } from '@prisma/client';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import {
  JwtAuthGuard,
  type JwtPayload,
} from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { BuatKelasDto } from './dto/buat-kelas.dto';
import { DaftarSiswaQueryDto } from './dto/daftar-siswa-query.dto';
import { GuruService } from './guru.service';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.GURU)
@Controller('guru')
export class GuruController {
  constructor(private readonly guruService: GuruService) {}

  @Get('kelas-saya')
  kelasSaya(@CurrentUser() user: JwtPayload) {
    return this.guruService.kelasSaya(user.sub);
  }

  @Post('kelas')
  buatKelas(@CurrentUser() user: JwtPayload, @Body() dto: BuatKelasDto) {
    return this.guruService.buatKelas(user.sub, dto);
  }

  @Get('siswa')
  daftarSiswa(
    @CurrentUser() user: JwtPayload,
    @Query() query: DaftarSiswaQueryDto,
  ) {
    return this.guruService.daftarSiswa(user.sub, query.kelas);
  }

  @Get('siswa/:id')
  detailSiswa(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.guruService.detailSiswa(user.sub, id);
  }

  @Get('kelas')
  daftarKelas(@CurrentUser() user: JwtPayload) {
    return this.guruService.daftarKelas(user.sub);
  }

  @Get('ringkasan')
  ringkasan(@CurrentUser() user: JwtPayload) {
    return this.guruService.ringkasan(user.sub);
  }
}
