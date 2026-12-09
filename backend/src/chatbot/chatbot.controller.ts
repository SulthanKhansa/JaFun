import {
  Body,
  Controller,
  Delete,
  Get,
  Post,
  UseGuards,
} from '@nestjs/common';
import { Role } from '@prisma/client';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { ChatbotService } from './chatbot.service';
import { TanyaDto } from './dto/tanya.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.SISWA)
@Controller('chatbot')
export class ChatbotController {
  constructor(private readonly chatbotService: ChatbotService) {}

  @Post('tanya')
  tanya(@CurrentUser() user: JwtPayload, @Body() dto: TanyaDto) {
    return this.chatbotService.tanya(user.sub, dto);
  }

  @Get('riwayat')
  riwayat(@CurrentUser() user: JwtPayload) {
    return this.chatbotService.riwayat(user.sub);
  }

  @Delete('riwayat')
  hapus(@CurrentUser() user: JwtPayload) {
    return this.chatbotService.hapusRiwayat(user.sub);
  }
}
