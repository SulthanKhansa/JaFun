import { Injectable, NotFoundException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { BadgesService } from '../badges/badges.service';
import {
  getLevel,
  getLevelLabel,
  getPoinSampaiLevelBerikutnya,
} from '../common/level.util';
import { PrismaService } from '../prisma/prisma.service';
import { UpdateSiswaDto } from './dto/update-siswa.dto';

@Injectable()
export class SiswaService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly badges: BadgesService,
  ) {}

  async getProfile(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || user.role !== Role.SISWA) {
      throw new NotFoundException('Siswa tidak ditemukan');
    }

    const [jumlahLencana, kehadiran] = await Promise.all([
      this.prisma.userBadge.count({ where: { userId } }),
      this.countKehadiran(userId),
    ]);

    return {
      id: user.id,
      nama: user.nama,
      nisn: user.nisn,
      kelas: user.kelas,
      sekolah: user.sekolah,
      totalPoin: user.totalPoin,
      level: getLevel(user.totalPoin),
      levelLabel: getLevelLabel(user.totalPoin),
      poinSampaiLevelBerikutnya: getPoinSampaiLevelBerikutnya(user.totalPoin),
      jumlahLencana,
      kehadiran,
      createdAt: user.createdAt,
    };
  }

  async listLencana(userId: string) {
    await this.ensureSiswa(userId);
    return this.badges.listForUser(userId);
  }

  async updateProfile(userId: string, dto: UpdateSiswaDto) {
    await this.ensureSiswa(userId);

    await this.prisma.user.update({
      where: { id: userId },
      data: {
        ...(dto.nama !== undefined ? { nama: dto.nama } : {}),
        ...(dto.kelas !== undefined ? { kelas: dto.kelas } : {}),
        ...(dto.sekolah !== undefined ? { sekolah: dto.sekolah } : {}),
      },
    });

    return this.getProfile(userId);
  }

  private async ensureSiswa(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { role: true },
    });
    if (!user || user.role !== Role.SISWA) {
      throw new NotFoundException('Siswa tidak ditemukan');
    }
  }

  private async countKehadiran(userId: string) {
    const rows = await this.prisma.$queryRaw<Array<{ jumlah: bigint }>>`
      SELECT COUNT(DISTINCT hari) AS jumlah FROM (
        SELECT DATE("createdAt") AS hari FROM game_scores WHERE "userId" = ${userId}
        UNION
        SELECT DATE("updatedAt") AS hari FROM flashcard_progress WHERE "userId" = ${userId}
      ) AS aktivitas
    `;
    return Number(rows[0]?.jumlah ?? 0);
  }
}
