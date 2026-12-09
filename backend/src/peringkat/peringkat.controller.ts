import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { Role } from '@prisma/client';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { PeringkatQueryDto } from './dto/peringkat-query.dto';
import { PeringkatService } from './peringkat.service';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.SISWA)
@Controller('peringkat')
export class PeringkatController {
  constructor(private readonly peringkatService: PeringkatService) {}

  @Get('global')
  global(
    @CurrentUser() user: JwtPayload,
    @Query() query: PeringkatQueryDto,
  ) {
    return this.peringkatService.global(user.sub, query.limit);
  }

  @Get('kelas')
  kelas(@CurrentUser() user: JwtPayload, @Query() query: PeringkatQueryDto) {
    return this.peringkatService.kelas(user.sub, query.limit);
  }
}
