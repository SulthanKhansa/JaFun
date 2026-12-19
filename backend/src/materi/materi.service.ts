import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

export interface BerkasUnggahan {
  originalname: string;
  mimetype: string;
  size: number;
  buffer: Buffer;
}

interface Pengguna {
  sub: string;
  role: Role;
}

const MAKS_UKURAN = 10 * 1024 * 1024;
// Kuota per guru (ADMIN dikecualikan).
export const MAKS_JUMLAH_MATERI_GURU = 30;
export const MAKS_TOTAL_UKURAN_GURU = 150 * 1024 * 1024;

@Injectable()
export class MateriService {
  constructor(private readonly prisma: PrismaService) {}

  async list(user: Pengguna) {
    let where: Prisma.MaterialWhereInput = {};
    if (user.role === Role.GURU) {
      where = {
        OR: [{ kelasId: null }, { kelas: { guruId: user.sub } }],
      };
    } else if (user.role === Role.SISWA) {
      where = {
        OR: [
          { kelasId: null },
          { kelas: { anggota: { some: { userId: user.sub } } } },
        ],
      };
    }

    const daftar = await this.prisma.material.findMany({
      where,
      orderBy: [{ urutan: 'asc' }, { createdAt: 'desc' }],
      select: {
        id: true,
        judul: true,
        deskripsi: true,
        fileName: true,
        ukuran: true,
        createdAt: true,
        kelasId: true,
        kelas: { select: { nama: true } },
        owner: { select: { nama: true } },
      },
    });

    return daftar.map((item) => ({
      id: item.id,
      judul: item.judul,
      deskripsi: item.deskripsi,
      fileName: item.fileName,
      ukuran: item.ukuran,
      createdAt: item.createdAt,
      kelasId: item.kelasId,
      kelasNama: item.kelas?.nama ?? null,
      pemilik: item.owner?.nama ?? 'JaFun',
    }));
  }

  async berkas(id: number, user: Pengguna) {
    const materi = await this.prisma.material.findUnique({
      where: { id },
      select: {
        isi: true,
        fileName: true,
        mimeType: true,
        kelasId: true,
        kelas: { select: { guruId: true } },
      },
    });
    if (!materi) throw new NotFoundException('Modul tidak ditemukan');

    if (user.role !== Role.ADMIN && materi.kelasId) {
      if (user.role === Role.GURU) {
        if (materi.kelas?.guruId !== user.sub) {
          throw new ForbiddenException('Modul ini bukan milik kelasmu');
        }
      } else {
        const anggota = await this.prisma.anggotaKelas.findUnique({
          where: {
            userId_kelasId: { userId: user.sub, kelasId: materi.kelasId },
          },
          select: { id: true },
        });
        if (!anggota) {
          throw new ForbiddenException('Kamu tidak punya akses ke modul ini');
        }
      }
    }

    return {
      isi: materi.isi,
      fileName: materi.fileName,
      mimeType: materi.mimeType,
    };
  }

  /** Pastikan kelas ada dan dimiliki guru yang mengunggah. */
  async pastikanPemilikKelas(guruId: string, kelasId: string) {
    const kelas = await this.prisma.kelasGuru.findUnique({
      where: { id: kelasId },
      select: { guruId: true },
    });
    if (!kelas) throw new NotFoundException('Kelas tidak ditemukan');
    if (kelas.guruId !== guruId) {
      throw new ForbiddenException('Kelas ini bukan milikmu');
    }
  }

  async create(
    judul: string,
    deskripsi: string,
    file: BerkasUnggahan | undefined,
    opsi?: { kelasId?: string | null; ownerId?: string | null; role?: Role },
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
    // Jangan percaya mimetype dari klien: PDF asli diawali "%PDF-".
    const header = file.buffer?.subarray(0, 5).toString('latin1');
    if (header !== '%PDF-') {
      throw new BadRequestException('File bukan PDF yang valid');
    }

    if (opsi?.role === Role.GURU && opsi.ownerId) {
      const [jumlahMateri, totalUkuran] = await Promise.all([
        this.prisma.material.count({
          where: { ownerId: opsi.ownerId },
        }),
        this.prisma.material.aggregate({
          where: { ownerId: opsi.ownerId },
          _sum: { ukuran: true },
        }),
      ]);
      if (jumlahMateri >= MAKS_JUMLAH_MATERI_GURU) {
        throw new BadRequestException(
          `Kuota materi guru maksimal ${MAKS_JUMLAH_MATERI_GURU} modul.`,
        );
      }
      const terpakai = totalUkuran._sum.ukuran ?? 0;
      if (terpakai + file.size > MAKS_TOTAL_UKURAN_GURU) {
        throw new BadRequestException(
          'Total ukuran materi guru maksimal 150 MB.',
        );
      }
    }

    const materi = await this.prisma.material.create({
      data: {
        judul: judul.trim(),
        deskripsi: deskripsi?.trim() ?? '',
        fileName: file.originalname,
        mimeType: 'application/pdf',
        ukuran: file.size,
        isi: new Uint8Array(file.buffer),
        kelasId: opsi?.kelasId ?? null,
        ownerId: opsi?.ownerId ?? null,
      },
      select: {
        id: true,
        judul: true,
        deskripsi: true,
        fileName: true,
        ukuran: true,
        createdAt: true,
        kelasId: true,
        kelas: { select: { nama: true } },
      },
    });

    return {
      id: materi.id,
      judul: materi.judul,
      deskripsi: materi.deskripsi,
      fileName: materi.fileName,
      ukuran: materi.ukuran,
      createdAt: materi.createdAt,
      kelasId: materi.kelasId,
      kelasNama: materi.kelas?.nama ?? null,
    };
  }

  async remove(id: number, user?: Pengguna) {
    const materi = await this.prisma.material.findUnique({
      where: { id },
      select: {
        id: true,
        ownerId: true,
        kelasId: true,
        kelas: { select: { guruId: true } },
      },
    });
    if (!materi) throw new NotFoundException('Modul tidak ditemukan');

    if (user && user.role !== Role.ADMIN) {
      const pemilikKelas = materi.kelas?.guruId === user.sub;
      if (!pemilikKelas && materi.ownerId !== user.sub) {
        throw new ForbiddenException('Kamu tidak bisa menghapus modul ini');
      }
    }

    await this.prisma.material.delete({ where: { id } });
    return { pesan: 'Modul dihapus' };
  }
}
