import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export const BADGE_KODE = {
  POIN_PERTAMA: 'POIN_PERTAMA',
  MASTER_AKSARA: 'MASTER_AKSARA',
  RAJIN_BELAJAR: 'RAJIN_BELAJAR',
} as const;

@Injectable()
export class BadgesService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Cek syarat semua lencana lalu berikan yang belum dimiliki.
   * Aman dipanggil berkali-kali (idempoten).
   */
  async syncBadges(userId: string): Promise<string[]> {
    const [user, completedAksara, distinctDays] = await Promise.all([
      this.prisma.user.findUnique({
        where: { id: userId },
        select: { totalPoin: true },
      }),
      this.prisma.flashcardProgress.count({
        where: { userId, completed: true },
      }),
      this.prisma.$queryRaw<Array<{ jumlah: bigint }>>`
        SELECT COUNT(DISTINCT DATE("createdAt")) AS jumlah
        FROM game_scores
        WHERE "userId" = ${userId}
      `,
    ]);

    if (!user) return [];

    const layak: string[] = [];
    if (user.totalPoin >= 100) layak.push(BADGE_KODE.POIN_PERTAMA);
    if (completedAksara >= 20) layak.push(BADGE_KODE.MASTER_AKSARA);
    if (Number(distinctDays[0]?.jumlah ?? 0) >= 5) {
      layak.push(BADGE_KODE.RAJIN_BELAJAR);
    }

    if (layak.length === 0) return [];

    const badges = await this.prisma.badge.findMany({
      where: { kode: { in: layak } },
      select: { id: true, kode: true },
    });

    if (badges.length === 0) return [];

    const sudahDimiliki = await this.prisma.userBadge.findMany({
      where: { userId, badgeId: { in: badges.map((badge) => badge.id) } },
      select: { badgeId: true },
    });
    const dimilikiSet = new Set(sudahDimiliki.map((item) => item.badgeId));
    const baru = badges.filter((badge) => !dimilikiSet.has(badge.id));

    if (baru.length === 0) return [];

    await this.prisma.userBadge.createMany({
      data: baru.map((badge) => ({ userId, badgeId: badge.id })),
      skipDuplicates: true,
    });

    return baru.map((badge) => badge.kode);
  }

  async listForUser(userId: string) {
    const [allBadges, owned] = await Promise.all([
      this.prisma.badge.findMany({ orderBy: { judul: 'asc' } }),
      this.prisma.userBadge.findMany({ where: { userId } }),
    ]);

    const ownedMap = new Map(owned.map((item) => [item.badgeId, item.earnedAt]));

    return allBadges.map((badge) => ({
      kode: badge.kode,
      judul: badge.judul,
      deskripsi: badge.deskripsi,
      ikon: badge.ikon,
      warna: badge.warna,
      dimiliki: ownedMap.has(badge.id),
      earnedAt: ownedMap.get(badge.id) ?? null,
    }));
  }
}
