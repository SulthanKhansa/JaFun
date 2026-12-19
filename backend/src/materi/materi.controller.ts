import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseIntPipe,
  Post,
  Res,
  StreamableFile,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Role } from '@prisma/client';
import type { Response } from 'express';
import { memoryStorage } from 'multer';
import { SkipThrottle, Throttle } from '@nestjs/throttler';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import {
  JwtAuthGuard,
  type JwtPayload,
} from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { UserThrottlerGuard } from '../auth/guards/user-throttler.guard';
import {
  NAMA_THROTTLER_HARI,
  NAMA_THROTTLER_MENIT,
} from '../common/throttler.config';
import { MateriService, type BerkasUnggahan } from './materi.service';

const BATAS_PDF = 10 * 1024 * 1024;

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('materi')
export class MateriController {
  constructor(private readonly materiService: MateriService) {}

  @Get()
  list(@CurrentUser() user: JwtPayload) {
    return this.materiService.list(user);
  }

  @Get(':id/file')
  async file(
    @CurrentUser() user: JwtPayload,
    @Param('id', ParseIntPipe) id: number,
    @Res({ passthrough: true }) res: Response,
  ) {
    const materi = await this.materiService.berkas(id, user);
    res.set({
      'Content-Type': materi.mimeType,
      'Content-Disposition': `inline; filename*=UTF-8''${encodeURIComponent(
        materi.fileName,
      )}`,
    });
    return new StreamableFile(Buffer.from(materi.isi));
  }

  @Post()
  @Roles(Role.GURU, Role.ADMIN)
  @UseGuards(UserThrottlerGuard)
  @SkipThrottle({ [NAMA_THROTTLER_MENIT]: true, [NAMA_THROTTLER_HARI]: true })
  @Throttle({ default: { limit: 10, ttl: 3_600_000 } })
  @UseInterceptors(
    FileInterceptor('file', {
      storage: memoryStorage(),
      limits: { fileSize: BATAS_PDF, files: 1 },
    }),
  )
  async unggah(
    @CurrentUser() user: JwtPayload,
    @Body('judul') judul: string,
    @Body('deskripsi') deskripsi: string,
    @Body('kelasId') kelasId: string,
    @UploadedFile() file: BerkasUnggahan | undefined,
  ) {
    if (!file) {
      throw new BadRequestException('File PDF wajib diunggah');
    }

    if (user.role === Role.GURU) {
      if (!kelasId) {
        throw new BadRequestException('Kelas wajib dipilih');
      }
      await this.materiService.pastikanPemilikKelas(user.sub, kelasId);
      return this.materiService.create(judul, deskripsi, file, {
        kelasId,
        ownerId: user.sub,
        role: user.role,
      });
    }

    return this.materiService.create(judul, deskripsi, file, {
      kelasId: kelasId || null,
      ownerId: user.sub,
      role: user.role,
    });
  }

  @Delete(':id')
  @Roles(Role.GURU, Role.ADMIN)
  hapus(
    @CurrentUser() user: JwtPayload,
    @Param('id', ParseIntPipe) id: number,
  ) {
    return this.materiService.remove(id, user);
  }
}
