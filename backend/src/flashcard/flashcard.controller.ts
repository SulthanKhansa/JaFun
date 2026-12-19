import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { SkipThrottle, Throttle } from '@nestjs/throttler';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { UserThrottlerGuard } from '../auth/guards/user-throttler.guard';
import {
  NAMA_THROTTLER_HARI,
  NAMA_THROTTLER_MENIT,
} from '../common/throttler.config';
import { ProgressFlashcardDto } from './dto/progress-flashcard.dto';
import { SimpanSetDto } from './dto/simpan-set.dto';
import { FlashcardService } from './flashcard.service';

@UseGuards(JwtAuthGuard)
@Controller('flashcard')
export class FlashcardController {
  constructor(private readonly flashcardService: FlashcardService) {}

  @Get('sets')
  list(@CurrentUser() user: JwtPayload) {
    return this.flashcardService.list(user);
  }

  @Post('sets')
  create(@CurrentUser() user: JwtPayload, @Body() dto: SimpanSetDto) {
    return this.flashcardService.create(user, dto);
  }

  @Get('sets/:id')
  detail(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.flashcardService.detail(user, id);
  }

  @Patch('sets/:id')
  update(
    @CurrentUser() user: JwtPayload,
    @Param('id') id: string,
    @Body() dto: SimpanSetDto,
  ) {
    return this.flashcardService.update(user, id, dto);
  }

  @Delete('sets/:id')
  remove(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.flashcardService.remove(user, id);
  }

  @Post('progress')
  @UseGuards(UserThrottlerGuard)
  @SkipThrottle({ [NAMA_THROTTLER_MENIT]: true, [NAMA_THROTTLER_HARI]: true })
  @Throttle({ default: { limit: 120, ttl: 60_000 } })
  progress(@CurrentUser() user: JwtPayload, @Body() dto: ProgressFlashcardDto) {
    return this.flashcardService.updateProgress(user.sub, dto);
  }
}
