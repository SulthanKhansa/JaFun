import { GameType } from '@prisma/client';
import { IsEnum, IsInt, Max, Min } from 'class-validator';

export class CreateGameScoreDto {
  @IsEnum(GameType)
  game: GameType;

  @IsInt()
  @Min(0)
  @Max(1_000_000)
  score: number;

  @IsInt()
  @Min(0)
  @Max(86_400)
  durationSec: number;
}
