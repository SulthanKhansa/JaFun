import { Injectable, NotFoundException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { getLevel, getLevelLabel } from '../common/level.util';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class PeringkatService {
  constructor(private readonly prisma: PrismaService) {}

  async global(userId: string, limit = 20) {
    return this.susun(userId, limit);
  }

  async kelas(userId: string, limit = 20) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { kelas: true },
    });
    if (!user?.kelas) {
      throw new NotFoundException('Kamu belum terdaftar di kelas mana pun');
    }
    return this.susun(userId, limit, user.kelas);
  }

  private async susun(userId: string, limit: number, kelas?: string) {
    const siswa = await this.prisma.user.findMany({
      where: {
        role: Role.SISWA,
        emailVerified: true,
        ...(kelas ? { kelas } : {}),
      },
      orderBy: [{ totalPoin: 'desc' }, { nama: 'asc' }],
      take: limit,
      select: {
        id: true,
        nama: true,
        totalPoin: true,
        kelas: true,
      },
    });

    return {
      kelas: kelas ?? null,
      diperbaruiPada: new Date().toISOString(),
      peringkat: siswa.map((item, index) => ({
        rank: index + 1,
        id: item.id,
        nama: item.nama,
        kelas: item.kelas,
        score: item.totalPoin,
        level: getLevel(item.totalPoin),
        label: getLevelLabel(item.totalPoin),
        isMe: item.id === userId,
      })),
    };
  }
}
