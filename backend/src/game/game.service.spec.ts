import { BadRequestException } from '@nestjs/common';
import { GameType } from '@prisma/client';
import { BadgesService } from '../badges/badges.service';
import { PrismaService } from '../prisma/prisma.service';
import {
  BATAS_SKOR_GAME,
  GameService,
  MAKS_POIN_HARIAN,
} from './game.service';

function buatPrisma() {
  return {
    gameScore: {
      findMany: jest.fn().mockResolvedValue([]),
      aggregate: jest.fn().mockResolvedValue({ _sum: { score: 0 } }),
      create: jest.fn().mockImplementation(
        async (args: {
          data: {
            userId: string;
            game: GameType;
            score: number;
            durationSec: number;
          };
        }) => ({ id: 'skor-1', ...args.data }),
      ),
    },
    user: {
      update: jest.fn().mockImplementation(
        async (args: { data: { totalPoin: { increment: number } } }) => ({
          totalPoin: args.data.totalPoin.increment,
        }),
      ),
    },
  };
}

describe('GameService batas skor dan poin harian', () => {
  let prisma: ReturnType<typeof buatPrisma>;
  let badges: { syncBadges: jest.Mock };
  let service: GameService;

  beforeEach(() => {
    prisma = buatPrisma();
    badges = { syncBadges: jest.fn().mockResolvedValue([]) };
    service = new GameService(
      prisma as unknown as PrismaService,
      badges as unknown as BadgesService,
    );
  });

  it('menolak skor di atas batas masing-masing game', async () => {
    const kasus: [GameType, number][] = [
      [GameType.BLOCK_BLAST, BATAS_SKOR_GAME[GameType.BLOCK_BLAST] + 1],
      [GameType.KETAPEL, BATAS_SKOR_GAME[GameType.KETAPEL] + 1],
      [GameType.TULIS_AKSARA, BATAS_SKOR_GAME[GameType.TULIS_AKSARA] + 1],
    ];
    for (const [game, score] of kasus) {
      await expect(
        service.simpanSkor('user-1', {
          game,
          score,
          durationSec: 90,
        }),
      ).rejects.toBeInstanceOf(BadRequestException);
    }
    expect(prisma.gameScore.create).not.toHaveBeenCalled();
    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it('menolak skor tinggi dalam durasi yang terlalu singkat', async () => {
    // KETAPEL: 100 poin minimal butuh 10 detik.
    await expect(
      service.simpanSkor('user-1', {
        game: GameType.KETAPEL,
        score: 100,
        durationSec: 5,
      }),
    ).rejects.toThrow(/terlalu singkat/);
    // BLOCK_BLAST: 5.000 poin minimal butuh ceil(5000/324) = 16 detik.
    await expect(
      service.simpanSkor('user-1', {
        game: GameType.BLOCK_BLAST,
        score: 5000,
        durationSec: 1,
      }),
    ).rejects.toThrow(/terlalu singkat/);
    expect(prisma.gameScore.create).not.toHaveBeenCalled();
  });

  it('menerima skor wajar dan menambah totalPoin', async () => {
    const hasil = await service.simpanSkor('user-1', {
      game: GameType.BLOCK_BLAST,
      score: 1200,
      durationSec: 90,
    });
    expect(prisma.gameScore.create).toHaveBeenCalledWith({
      data: {
        userId: 'user-1',
        game: GameType.BLOCK_BLAST,
        score: 1200,
        durationSec: 90,
      },
    });
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'user-1' },
      data: { totalPoin: { increment: 1200 } },
      select: { totalPoin: true },
    });
    expect(hasil.score).toBe(1200);
  });

  it('hanya menambah poin sampai batas harian, skor tetap tersimpan', async () => {
    prisma.gameScore.aggregate.mockResolvedValue({
      _sum: { score: 4000 },
    });
    await service.simpanSkor('user-1', {
      game: GameType.BLOCK_BLAST,
      score: 3000,
      durationSec: 90,
    });
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'user-1' },
      data: { totalPoin: { increment: MAKS_POIN_HARIAN - 4000 } },
      select: { totalPoin: true },
    });
    // Riwayat tetap menyimpan skor penuh.
    expect(prisma.gameScore.create).toHaveBeenCalledWith({
      data: expect.objectContaining({ score: 3000 }),
    });
  });

  it('tidak menambah poin sama sekali bila kuota harian sudah penuh', async () => {
    prisma.gameScore.aggregate.mockResolvedValue({
      _sum: { score: MAKS_POIN_HARIAN },
    });
    await service.simpanSkor('user-1', {
      game: GameType.KETAPEL,
      score: 80,
      durationSec: 30,
    });
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'user-1' },
      data: { totalPoin: { increment: 0 } },
      select: { totalPoin: true },
    });
    expect(prisma.gameScore.create).toHaveBeenCalledTimes(1);
  });
});
