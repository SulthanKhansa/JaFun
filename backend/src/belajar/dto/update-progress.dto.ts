import { IsBoolean, IsInt, Min } from 'class-validator';

export class UpdateProgressDto {
  @IsInt()
  @Min(1)
  aksaraId: number;

  @IsBoolean()
  benar: boolean;
}
