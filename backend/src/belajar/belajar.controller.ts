import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { Role } from '@prisma/client';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { BelajarService } from './belajar.service';
import { UpdateProgressDto } from './dto/update-progress.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.SISWA)
@Controller('belajar')
export class BelajarController {
  constructor(private readonly belajarService: BelajarService) {}

  @Get('modul')
  listModul(@CurrentUser() user: JwtPayload) {
    return this.belajarService.listModul(user.sub);
  }

  @Get('modul/:slug')
  detailModul(@CurrentUser() user: JwtPayload, @Param('slug') slug: string) {
    return this.belajarService.detailModul(user.sub, slug);
  }

  @Post('progress')
  updateProgress(
    @CurrentUser() user: JwtPayload,
    @Body() dto: UpdateProgressDto,
  ) {
    return this.belajarService.updateProgress(user.sub, dto);
  }
}
