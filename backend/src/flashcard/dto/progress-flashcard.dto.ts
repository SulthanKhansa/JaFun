import { Type } from 'class-transformer';
import { IsBoolean, IsInt, Min } from 'class-validator';

export class ProgressFlashcardDto {
  @Type(() => Number)
  @IsInt()
  @Min(1)
  flashcardId: number;

  @IsBoolean()
  benar: boolean;
}
