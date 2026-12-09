import { Injectable } from '@nestjs/common';
import { BadgesService } from '../badges/badges.service';
import { PrismaService } from '../prisma/prisma.service';
import { CreateGameScoreDto } from './dto/create-game-score.dto';

@Injectable()
export class GameService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly badges: BadgesService,
  ) {}

  async simpanSkor(userId: string, dto: CreateGameScoreDto) {
    const riwayatSebelum = await this.prisma.gameScore.findMany({
      where: { userId, game: dto.game },
      orderBy: { score: 'desc' },
      take: 1,
      select: { score: true },
    });

    const score = await this.prisma.gameScore.create({
      data: {
        userId,
        game: dto.game,
        score: dto.score,
        durationSec: dto.durationSec,
      },
    });

    const user = await this.prisma.user.update({
      where: { id: userId },
      data: { totalPoin: { increment: dto.score } },
      select: { totalPoin: true },
    });

    const lencanaBaru = await this.badges.syncBadges(userId);

    return {
      id: score.id,
      game: score.game,
      score: score.score,
      durationSec: score.durationSec,
      rekorBaru:
        riwayatSebelum.length === 0 || dto.score > riwayatSebelum[0].score,
      terbaik: Math.max(dto.score, riwayatSebelum[0]?.score ?? 0),
      totalPoin: user.totalPoin,
      lencanaBaru,
    };
  }

  async riwayat(userId: string) {
    const [riwayat, grup, totalMain] = await Promise.all([
      this.prisma.gameScore.findMany({
        where: { userId },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
      this.prisma.gameScore.groupBy({
        by: ['game'],
        where: { userId },
        _max: { score: true },
        _count: { _all: true },
      }),
      this.prisma.gameScore.count({ where: { userId } }),
    ]);

    return {
      totalMain,
      perGame: grup.map((item) => ({
        game: item.game,
        terbaik: item._max.score ?? 0,
        jumlahMain: item._count._all,
      })),
      riwayat,
    };
  }
}
