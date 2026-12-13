import {
  Body,
  Controller,
  DefaultValuePipe,
  Delete,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Query,
  UseGuards,
} from '@nestjs/common';
import { Role } from '@prisma/client';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { AdminService } from './admin.service';
import { CariUserDto } from './dto/cari-user.dto';
import { UbahUserDto } from './dto/ubah-user.dto';

@Controller('admin')
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.ADMIN)
export class AdminController {
  constructor(private readonly adminService: AdminService) {}

  @Get('ringkasan')
  ringkasan() {
    return this.adminService.ringkasan();
  }

  @Get('users')
  daftarUser(@Query() query: CariUserDto) {
    return this.adminService.daftarUser(query);
  }

  @Patch('users/:id')
  ubahUser(
    @Param('id') id: string,
    @Body() dto: UbahUserDto,
    @CurrentUser() admin: JwtPayload,
  ) {
    return this.adminService.ubahUser(id, dto, admin.sub);
  }

  @Delete('users/:id')
  hapusUser(@Param('id') id: string, @CurrentUser() admin: JwtPayload) {
    return this.adminService.hapusUser(id, admin.sub);
  }

  @Get('modul')
  daftarModul() {
    return this.adminService.daftarModul();
  }

  @Get('lencana')
  daftarLencana() {
    return this.adminService.daftarLencana();
  }

  @Get('skor')
  skorTerbaru(
    @Query('limit', new DefaultValuePipe(20), ParseIntPipe) limit: number,
  ) {
    return this.adminService.skorTerbaru(limit);
  }

  @Get('chat')
  chatTerbaru(
    @Query('limit', new DefaultValuePipe(20), ParseIntPipe) limit: number,
  ) {
    return this.adminService.chatTerbaru(limit);
  }
}
