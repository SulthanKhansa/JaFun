import { Injectable, NotFoundException } from '@nestjs/common';
import { BadgesService } from '../badges/badges.service';
import { PrismaService } from '../prisma/prisma.service';
import { UpdateProgressDto } from './dto/update-progress.dto';

const POIN_PER_AKSARA = 10;

@Injectable()
export class BelajarService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly badges: BadgesService,
  ) {}

  async listModul(userId: string) {
    const [modules, progress] = await Promise.all([
      this.prisma.module.findMany({
        orderBy: { urutan: 'asc' },
        include: { aksara: { select: { id: true } } },
      }),
      this.prisma.flashcardProgress.findMany({
        where: { userId, completed: true },
        select: { aksara: { select: { modulId: true } } },
      }),
    ]);

    const selesaiPerModul = new Map<number, number>();
    for (const item of progress) {
      const modulId = item.aksara.modulId;
      selesaiPerModul.set(modulId, (selesaiPerModul.get(modulId) ?? 0) + 1);
    }

    return modules.map((modul) => {
      const total = modul.aksara.length;
      const selesai = selesaiPerModul.get(modul.id) ?? 0;
      return {
        id: modul.id,
        slug: modul.slug,
        judul: modul.judul,
        deskripsi: modul.deskripsi,
        totalAksara: total,
        selesai,
        progress: total === 0 ? 0 : Number((selesai / total).toFixed(2)),
        persen: total === 0 ? 0 : Math.round((selesai / total) * 100),
      };
    });
  }

  async detailModul(userId: string, slug: string) {
    const modul = await this.prisma.module.findUnique({
      where: { slug },
      include: {
        aksara: {
          orderBy: { urutan: 'asc' },
          include: {
            progress: {
              where: { userId },
              select: { completed: true, correct: true, wrong: true },
            },
          },
        },
      },
    });

    if (!modul) {
      throw new NotFoundException('Modul tidak ditemukan');
    }

    const daftar = modul.aksara.map((aksara) => {
      const progres = aksara.progress[0];
      return {
        id: aksara.id,
        aksara: aksara.aksara,
        latin: aksara.latin,
        completed: progres?.completed ?? false,
        correct: progres?.correct ?? 0,
        wrong: progres?.wrong ?? 0,
      };
    });

    const selesai = daftar.filter((item) => item.completed).length;

    return {
      id: modul.id,
      slug: modul.slug,
      judul: modul.judul,
      deskripsi: modul.deskripsi,
      totalAksara: daftar.length,
      selesai,
      progress:
        daftar.length === 0 ? 0 : Number((selesai / daftar.length).toFixed(2)),
      persen:
        daftar.length === 0
          ? 0
          : Math.round((selesai / daftar.length) * 100),
      aksara: daftar,
    };
  }

  async updateProgress(userId: string, dto: UpdateProgressDto) {
    const aksara = await this.prisma.aksara.findUnique({
      where: { id: dto.aksaraId },
      select: { id: true },
    });
    if (!aksara) {
      throw new NotFoundException('Aksara tidak ditemukan');
    }

    const existing = await this.prisma.flashcardProgress.findUnique({
      where: {
        userId_aksaraId: { userId, aksaraId: dto.aksaraId },
      },
    });

    const baruSelesai = dto.benar && !existing?.completed;
    const poinDidapat = baruSelesai ? POIN_PER_AKSARA : 0;

    const updated = await this.prisma.$transaction(async (tx) => {
      const progress = existing
        ? await tx.flashcardProgress.update({
            where: { id: existing.id },
            data: {
              correct: { increment: dto.benar ? 1 : 0 },
              wrong: { increment: dto.benar ? 0 : 1 },
              ...(baruSelesai
                ? { completed: true, completedAt: new Date() }
                : {}),
            },
          })
        : await tx.flashcardProgress.create({
            data: {
              userId,
              aksaraId: dto.aksaraId,
              correct: dto.benar ? 1 : 0,
              wrong: dto.benar ? 0 : 1,
              completed: dto.benar,
              completedAt: dto.benar ? new Date() : null,
            },
          });

      const user = poinDidapat
        ? await tx.user.update({
            where: { id: userId },
            data: { totalPoin: { increment: poinDidapat } },
            select: { totalPoin: true },
          })
        : await tx.user.findUniqueOrThrow({
            where: { id: userId },
            select: { totalPoin: true },
          });

      return { progress, totalPoin: user.totalPoin };
    });

    const lencanaBaru = await this.badges.syncBadges(userId);

    return {
      aksaraId: dto.aksaraId,
      completed: updated.progress.completed,
      correct: updated.progress.correct,
      wrong: updated.progress.wrong,
      poinDidapat,
      totalPoin: updated.totalPoin,
      lencanaBaru,
    };
  }
}
