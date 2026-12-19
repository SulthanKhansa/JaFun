import { BadRequestException, Injectable } from '@nestjs/common';
import { GameType } from '@prisma/client';
import { BadgesService } from '../badges/badges.service';
import { PrismaService } from '../prisma/prisma.service';
import { CreateGameScoreDto } from './dto/create-game-score.dto';

// Batas skor per game, diturunkan dari aturan game di frontend lalu diberi
// margin 20%:
// - BLOCK_BLAST: 90 detik, potongan maks 6 sel (12 poin), maks 5 garis
//   (5 x 25) + bonus kuis 25 = 162 poin per penempatan. Asumsi longgar 1
//   penempatan/detik -> 90 x 162 = 14.580; +20% = 17.496 -> 17.500.
// - KETAPEL: maksimal 10 soal x 10 poin = 100; +20% = 120.
// - TULIS_AKSARA: setiap jawaban benar mengirim skor 15; +20% = 18.
export const BATAS_SKOR_GAME: Record<GameType, number> = {
  [GameType.BLOCK_BLAST]: 17_500,
  [GameType.KETAPEL]: 120,
  [GameType.TULIS_AKSARA]: 18,
};

// Batas laju poin per detik untuk menolak skor mustahil dalam durasi singkat.
// BLOCK_BLAST: 2 penempatan maks per detik x 162 = 324 poin/detik.
// KETAPEL: 1 soal benar per detik (animasi 0,62 detik + membidik) x 10 = 10.
// TULIS_AKSARA: durasi selalu dikirim 30 detik, pemeriksaan durasi dilewati.
const MAKS_POIN_PER_DETIK: Partial<Record<GameType, number>> = {
  [GameType.BLOCK_BLAST]: 324,
  [GameType.KETAPEL]: 10,
};

// Poin dari skor game yang boleh menambah totalPoin per user per hari (WIB).
export const MAKS_POIN_HARIAN = 5_000;

function awalHariWib(sekarang: Date): Date {
  const wib = new Date(sekarang.getTime() + 7 * 60 * 60 * 1000);
  const awalWibMs = Date.UTC(
    wib.getUTCFullYear(),
    wib.getUTCMonth(),
    wib.getUTCDate(),
  );
  return new Date(awalWibMs - 7 * 60 * 60 * 1000);
}

@Injectable()
export class GameService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly badges: BadgesService,
  ) {}

  async simpanSkor(userId: string, dto: CreateGameScoreDto) {
    this.validasiSkor(dto);

    const [riwayatSebelum, poinHariIni] = await Promise.all([
      this.prisma.gameScore.findMany({
        where: { userId, game: dto.game },
        orderBy: { score: 'desc' },
        take: 1,
        select: { score: true },
      }),
      this.prisma.gameScore.aggregate({
        where: {
          userId,
          createdAt: { gte: awalHariWib(new Date()) },
        },
        _sum: { score: true },
      }),
    ]);

    const sudahDapatHariIni = poinHariIni._sum.score ?? 0;
    const sisaKuotaHarian = Math.max(0, MAKS_POIN_HARIAN - sudahDapatHariIni);
    const poinDitambahkan = Math.min(dto.score, sisaKuotaHarian);

    // Skor tetap disimpan sebagai riwayat walau kuota poin harian habis.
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
      data: { totalPoin: { increment: poinDitambahkan } },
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

  private validasiSkor(dto: CreateGameScoreDto) {
    const batas = BATAS_SKOR_GAME[dto.game];
    if (batas === undefined) {
      throw new BadRequestException('Jenis game tidak dikenal');
    }
    if (dto.score > batas) {
      throw new BadRequestException(
        `Skor ${dto.game} melebihi batas maksimum ${batas}.`,
      );
    }
    const poinPerDetik = MAKS_POIN_PER_DETIK[dto.game];
    if (poinPerDetik && dto.score > 0) {
      const durasiMinimal = Math.ceil(dto.score / poinPerDetik);
      if (dto.durationSec < durasiMinimal) {
        throw new BadRequestException(
          `Durasi permainan terlalu singkat untuk skor tersebut (minimal ${durasiMinimal} detik).`,
        );
      }
    }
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
