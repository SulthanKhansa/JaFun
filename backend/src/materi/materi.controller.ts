import {
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Res,
  StreamableFile,
  UseGuards,
} from '@nestjs/common';
import type { Response } from 'express';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { MateriService } from './materi.service';

@UseGuards(JwtAuthGuard)
@Controller('materi')
export class MateriController {
  constructor(private readonly materiService: MateriService) {}

  @Get()
  list() {
    return this.materiService.list();
  }

  @Get(':id/file')
  async file(
    @Param('id', ParseIntPipe) id: number,
    @Res({ passthrough: true }) res: Response,
  ) {
    const materi = await this.materiService.berkas(id);
    res.set({
      'Content-Type': materi.mimeType,
      'Content-Disposition': `inline; filename*=UTF-8''${encodeURIComponent(
        materi.fileName,
      )}`,
    });
    return new StreamableFile(Buffer.from(materi.isi));
  }
}
