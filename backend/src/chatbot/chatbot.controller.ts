import {
  Body,
  Controller,
  Delete,
  Get,
  Post,
  UseGuards,
} from '@nestjs/common';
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
import { ChatbotService } from './chatbot.service';
import { TanyaDto } from './dto/tanya.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.SISWA)
@Controller('chatbot')
export class ChatbotController {
  constructor(private readonly chatbotService: ChatbotService) {}

  @Post('tanya')
  @UseGuards(UserThrottlerGuard)
  @SkipThrottle({ default: true })
  @Throttle({
    [NAMA_THROTTLER_MENIT]: { limit: 15, ttl: 60_000 },
    [NAMA_THROTTLER_HARI]: { limit: 150, ttl: 86_400_000 },
  })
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
