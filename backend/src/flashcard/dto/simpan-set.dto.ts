import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import { Trim } from '../../common/decorators/trim.decorator';

export class KartuDto {
  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  depan: string;

  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  belakang: string;
}

export class SimpanSetDto {
  @Trim()
  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  judul: string;

  @IsOptional()
  @Trim()
  @IsString()
  @MaxLength(300)
  deskripsi?: string;

  @IsOptional()
  @Trim()
  @IsString()
  kelasId?: string;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(300)
  @ValidateNested({ each: true })
  @Type(() => KartuDto)
  kartu: KartuDto[];
}
