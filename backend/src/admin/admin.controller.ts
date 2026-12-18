import {
  BadRequestException,
  Body,
  Controller,
  DefaultValuePipe,
  Delete,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Role } from '@prisma/client';
import { memoryStorage } from 'multer';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard, type JwtPayload } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { FlashcardService } from '../flashcard/flashcard.service';
import { SimpanSetDto } from '../flashcard/dto/simpan-set.dto';
import { MateriService, type BerkasUnggahan } from '../materi/materi.service';
import { AdminService } from './admin.service';
import { CariUserDto } from './dto/cari-user.dto';
import { UbahUserDto } from './dto/ubah-user.dto';

const BATAS_PDF = 10 * 1024 * 1024;

@Controller('admin')
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.ADMIN)
export class AdminController {
  constructor(
    private readonly adminService: AdminService,
    private readonly flashcardService: FlashcardService,
    private readonly materiService: MateriService,
  ) {}

  @Get('ringkasan')
  ringkasan() {
    return this.adminService.ringkasan();
  }

  @Get('users')
  daftarUser(@Query() query: CariUserDto) {
    return this.adminService.daftarUser(query);
  }

  @Patch('users/:id')
  ubahUser(
    @Param('id') id: string,
    @Body() dto: UbahUserDto,
    @CurrentUser() admin: JwtPayload,
  ) {
    return this.adminService.ubahUser(id, dto, admin.sub);
  }

  @Delete('users/:id')
  hapusUser(@Param('id') id: string, @CurrentUser() admin: JwtPayload) {
    return this.adminService.hapusUser(id, admin.sub);
  }

  // ---------- Set flashcard ----------

  @Get('sets')
  daftarSet() {
    return this.flashcardService.listAll();
  }

  @Get('sets/:id')
  detailSet(@Param('id') id: string) {
    return this.flashcardService.detailAdmin(id);
  }

  @Post('sets')
  buatSet(@Body() dto: SimpanSetDto) {
    return this.flashcardService.createOfficial(dto);
  }

  @Patch('sets/:id')
  ubahSet(@Param('id') id: string, @Body() dto: SimpanSetDto) {
    return this.flashcardService.updateAsAdmin(id, dto);
  }

  @Delete('sets/:id')
  hapusSet(@Param('id') id: string) {
    return this.flashcardService.removeAsAdmin(id);
  }

  // ---------- Modul PDF ----------

  @Get('materi')
  daftarMateri(@CurrentUser() admin: JwtPayload) {
    return this.materiService.list(admin);
  }

  @Post('materi')
  @UseInterceptors(
    FileInterceptor('file', {
      storage: memoryStorage(),
      limits: { fileSize: BATAS_PDF, files: 1 },
    }),
  )
  unggahMateri(
    @Body('judul') judul: string,
    @Body('deskripsi') deskripsi: string,
    @UploadedFile() file: BerkasUnggahan | undefined,
  ) {
    if (!file) {
      throw new BadRequestException('File PDF wajib diunggah');
    }
    return this.materiService.create(judul, deskripsi, file);
  }

  @Delete('materi/:id')
  hapusMateri(
    @CurrentUser() admin: JwtPayload,
    @Param('id', ParseIntPipe) id: number,
  ) {
    return this.materiService.remove(id, admin);
  }

  @Get('lencana')
  daftarLencana() {
    return this.adminService.daftarLencana();
  }

  @Get('skor')
  skorTerbaru(
    @Query('limit', new DefaultValuePipe(20), ParseIntPipe) limit: number,
  ) {
    return this.adminService.skorTerbaru(limit);
  }

  @Get('chat')
  chatTerbaru(
    @Query('limit', new DefaultValuePipe(20), ParseIntPipe) limit: number,
  ) {
    return this.adminService.chatTerbaru(limit);
  }
}
