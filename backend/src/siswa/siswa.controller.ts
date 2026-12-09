import { Body, Controller, Get, Patch, UseGuards } from '@nestjs/common';
import { Role } from '@prisma/client';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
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

  @Patch('me')
  update(@CurrentUser() user: JwtPayload, @Body() dto: UpdateSiswaDto) {
    return this.siswaService.updateProfile(user.sub, dto);
  }
}
