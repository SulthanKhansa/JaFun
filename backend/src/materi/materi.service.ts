import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export interface BerkasUnggahan {
  originalname: string;
  mimetype: string;
  size: number;
  buffer: Buffer;
}

const MAKS_UKURAN = 10 * 1024 * 1024;

@Injectable()
export class MateriService {
  constructor(private readonly prisma: PrismaService) {}

  async list() {
    return this.prisma.material.findMany({
      orderBy: [{ urutan: 'asc' }, { createdAt: 'desc' }],
      select: {
        id: true,
        judul: true,
        deskripsi: true,
        fileName: true,
        ukuran: true,
        createdAt: true,
      },
    });
  }

  async berkas(id: number) {
    const materi = await this.prisma.material.findUnique({
      where: { id },
      select: { isi: true, fileName: true, mimeType: true },
    });
    if (!materi) throw new NotFoundException('Modul tidak ditemukan');
    return materi;
  }

  async create(
    judul: string,
    deskripsi: string,
    file: BerkasUnggahan | undefined,
  ) {
    if (!judul || !judul.trim()) {
      throw new BadRequestException('Judul modul wajib diisi');
    }
    if (!file) {
      throw new BadRequestException('File PDF wajib diunggah');
    }
    if (file.mimetype !== 'application/pdf') {
      throw new BadRequestException('File harus berupa PDF');
    }
    if (file.size > MAKS_UKURAN) {
      throw new BadRequestException('Ukuran PDF maksimal 10 MB');
    }

    return this.prisma.material.create({
      data: {
        judul: judul.trim(),
        deskripsi: deskripsi?.trim() ?? '',
        fileName: file.originalname,
        mimeType: 'application/pdf',
        ukuran: file.size,
        isi: new Uint8Array(file.buffer),
      },
      select: {
        id: true,
        judul: true,
        deskripsi: true,
        fileName: true,
        ukuran: true,
        createdAt: true,
      },
    });
  }

  async remove(id: number) {
    const materi = await this.prisma.material.findUnique({ where: { id } });
    if (!materi) throw new NotFoundException('Modul tidak ditemukan');
    await this.prisma.material.delete({ where: { id } });
    return { pesan: 'Modul dihapus' };
  }
}
