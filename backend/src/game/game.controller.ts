import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { Role } from '@prisma/client';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { CreateGameScoreDto } from './dto/create-game-score.dto';
import { GameService } from './game.service';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.SISWA)
@Controller('game')
export class GameController {
  constructor(private readonly gameService: GameService) {}

  @Post('score')
  simpan(@CurrentUser() user: JwtPayload, @Body() dto: CreateGameScoreDto) {
    return this.gameService.simpanSkor(user.sub, dto);
  }

  @Get('score')
  riwayat(@CurrentUser() user: JwtPayload) {
    return this.gameService.riwayat(user.sub);
  }
}
