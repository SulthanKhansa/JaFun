import { Body, Controller, Get, Patch, Post, UseGuards } from '@nestjs/common';
import { Role } from '@prisma/client';
import { SkipThrottle, Throttle } from '@nestjs/throttler';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { UserThrottlerGuard } from '../auth/guards/user-throttler.guard';
import {
  NAMA_THROTTLER_HARI,
  NAMA_THROTTLER_MENIT,
} from '../common/throttler.config';
import { GabungKelasDto } from './dto/gabung-kelas.dto';
import { UpdateSiswaDto } from './dto/update-siswa.dto';
import { SiswaService } from './siswa.service';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.SISWA)
@Controller('siswa')
export class SiswaController {
  constructor(private readonly siswaService: SiswaService) {}

  @Get('me')
  me(@CurrentUser() user: JwtPayload) {
    return this.siswaService.getProfile(user.sub);
  }

  @Get('me/lencana')
  lencana(@CurrentUser() user: JwtPayload) {
    return this.siswaService.listLencana(user.sub);
  }

  @Get('me/misi-harian')
  misiHarian(@CurrentUser() user: JwtPayload) {
    return this.siswaService.misiHarian(user.sub);
  }

  @Post('me/gabung-kelas')
  @UseGuards(UserThrottlerGuard)
  @SkipThrottle({ [NAMA_THROTTLER_MENIT]: true, [NAMA_THROTTLER_HARI]: true })
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  gabungKelas(@CurrentUser() user: JwtPayload, @Body() dto: GabungKelasDto) {
    return this.siswaService.gabungKelas(user.sub, dto);
  }

  @Patch('me')
  update(@CurrentUser() user: JwtPayload, @Body() dto: UpdateSiswaDto) {
    return this.siswaService.updateProfile(user.sub, dto);
  }
}
