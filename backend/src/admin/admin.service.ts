import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CariUserDto } from './dto/cari-user.dto';
import { UbahUserDto } from './dto/ubah-user.dto';

const FIELD_USER = {
  id: true,
  nama: true,
  email: true,
  nisn: true,
  sekolah: true,
  kelas: true,
  role: true,
  emailVerified: true,
  totalPoin: true,
  createdAt: true,
} satisfies Prisma.UserSelect;

@Injectable()
export class AdminService {
  constructor(private readonly prisma: PrismaService) {}

  /** Angka ringkas untuk halaman utama dashboard admin. */
  async ringkasan() {
    const [
      totalSiswa,
      totalGuru,
      totalAdmin,
      belumVerifikasi,
      totalModul,
      totalAksara,
      totalLencana,
      totalSkor,
      totalChat,
      poin,
    ] = await this.prisma.$transaction([
      this.prisma.user.count({ where: { role: Role.SISWA } }),
      this.prisma.user.count({ where: { role: Role.GURU } }),
      this.prisma.user.count({ where: { role: Role.ADMIN } }),
      this.prisma.user.count({ where: { emailVerified: false } }),
      this.prisma.module.count(),
      this.prisma.aksara.count(),
      this.prisma.badge.count(),
      this.prisma.gameScore.count(),
      this.prisma.chatMessage.count(),
      this.prisma.user.aggregate({ _sum: { totalPoin: true } }),
    ]);

    return {
      totalSiswa,
      totalGuru,
      totalAdmin,
      belumVerifikasi,
      totalModul,
      totalAksara,
      totalLencana,
      totalSkor,
      totalChat,
      totalPoin: poin._sum.totalPoin ?? 0,
    };
  }

  async daftarUser(query: CariUserDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const cari = query.cari?.trim();

    const where: Prisma.UserWhereInput = {
      ...(query.role ? { role: query.role } : {}),
      ...(cari
        ? {
            OR: [
              { nama: { contains: cari, mode: 'insensitive' } },
              { email: { contains: cari, mode: 'insensitive' } },
              { nisn: { contains: cari, mode: 'insensitive' } },
              { kelas: { contains: cari, mode: 'insensitive' } },
              { sekolah: { contains: cari, mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const [data, total] = await this.prisma.$transaction([
      this.prisma.user.findMany({
        where,
        select: FIELD_USER,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.user.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  async ubahUser(id: string, dto: UbahUserDto, adminId: string) {
    const user = await this.prisma.user.findUnique({ where: { id } });
    if (!user) {
      throw new NotFoundException('Pengguna tidak ditemukan');
    }

    if (id === adminId && dto.role && dto.role !== Role.ADMIN) {
      throw new BadRequestException('Tidak bisa mengubah role akun sendiri');
    }

    return this.prisma.user.update({
      where: { id },
      data: {
        ...(dto.nama !== undefined ? { nama: dto.nama } : {}),
        ...(dto.role !== undefined ? { role: dto.role } : {}),
        ...(dto.kelas !== undefined ? { kelas: dto.kelas } : {}),
        ...(dto.sekolah !== undefined ? { sekolah: dto.sekolah } : {}),
        ...(dto.emailVerified !== undefined
          ? { emailVerified: dto.emailVerified }
          : {}),
      },
      select: FIELD_USER,
    });
  }

  async hapusUser(id: string, adminId: string) {
    if (id === adminId) {
      throw new BadRequestException('Tidak bisa menghapus akun sendiri');
    }

    const user = await this.prisma.user.findUnique({ where: { id } });
    if (!user) {
      throw new NotFoundException('Pengguna tidak ditemukan');
    }

    await this.prisma.user.delete({ where: { id } });
    return { pesan: 'Pengguna dihapus' };
  }

  async daftarModul() {
    return this.prisma.module.findMany({
      orderBy: { urutan: 'asc' },
      select: {
        id: true,
        slug: true,
        judul: true,
        deskripsi: true,
        urutan: true,
        _count: { select: { aksara: true } },
      },
    });
  }

  async daftarLencana() {
    return this.prisma.badge.findMany({
      orderBy: { judul: 'asc' },
      select: {
        id: true,
        kode: true,
        judul: true,
        deskripsi: true,
        _count: { select: { userBadges: true } },
      },
    });
  }

  async skorTerbaru(limit = 20) {
    return this.prisma.gameScore.findMany({
      orderBy: { createdAt: 'desc' },
      take: limit,
      select: {
        id: true,
        game: true,
        score: true,
        durationSec: true,
        createdAt: true,
        user: { select: { id: true, nama: true, kelas: true } },
      },
    });
  }

  async chatTerbaru(limit = 20) {
    return this.prisma.chatMessage.findMany({
      orderBy: { createdAt: 'desc' },
      take: limit,
      select: {
        id: true,
        role: true,
        pesan: true,
        createdAt: true,
        user: { select: { id: true, nama: true, kelas: true } },
      },
    });
  }
}
