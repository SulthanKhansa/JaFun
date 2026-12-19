import { Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AkunKedaluwarsaService } from './akun-kedaluwarsa.service';

interface AkunUji {
  id: string;
  emailVerified: boolean;
  role: Role;
  createdAt: Date;
  gameScores: unknown[];
  keanggotaanKelas: unknown[];
  chatMessages: unknown[];
  progress: unknown[];
  sets: unknown[];
  badges: unknown[];
  kelasDiajar: unknown[];
  materiDiunggah: unknown[];
}

function buatAkun(override: Partial<AkunUji> & { id: string }): AkunUji {
  return {
    emailVerified: false,
    role: Role.SISWA,
    createdAt: new Date('2026-11-01T00:00:00Z'),
    gameScores: [],
    keanggotaanKelas: [],
    chatMessages: [],
    progress: [],
    sets: [],
    badges: [],
    kelasDiajar: [],
    materiDiunggah: [],
    ...override,
  };
}

function evaluasi(data: AkunUji[], args: Record<string, any>) {
  const where = args.where ?? {};
  const cocok = data.filter((akun) => {
    if (
      where.emailVerified !== undefined &&
      akun.emailVerified !== where.emailVerified
    ) {
      return false;
    }
    if (where.role?.in && !where.role.in.includes(akun.role)) return false;
    if (where.createdAt?.lt && !(akun.createdAt < where.createdAt.lt)) {
      return false;
    }
    for (const relasi of [
      'gameScores',
      'keanggotaanKelas',
      'chatMessages',
      'progress',
      'sets',
      'badges',
      'kelasDiajar',
      'materiDiunggah',
    ] as const) {
      if (where[relasi]?.none && akun[relasi].length > 0) return false;
    }
    if (where.id?.in && !where.id.in.includes(akun.id)) return false;
    return true;
  });
  return args.take ? cocok.slice(0, args.take) : cocok;
}

describe('AkunKedaluwarsaService', () => {
  const sekarang = new Date('2026-12-19T12:00:00Z');

  it('menghapus akun lama belum terverifikasi tanpa data belajar, bukan akun baru/terverifikasi/admin', async () => {
    const data: AkunUji[] = [
      buatAkun({ id: 'lama-kosong' }),
      buatAkun({ id: 'lama-guru', role: Role.GURU }),
      buatAkun({
        id: 'lama-terverifikasi',
        emailVerified: true,
      }),
      buatAkun({
        id: 'baru-belum',
        createdAt: new Date('2026-12-18T12:00:00Z'),
      }),
      buatAkun({
        id: 'admin-lama',
        role: Role.ADMIN,
      }),
      buatAkun({
        id: 'lama-ada-skor',
        gameScores: [{ id: 'skor-1' }],
      }),
      buatAkun({
        id: 'lama-ada-chat',
        chatMessages: [{ id: 'chat-1' }],
      }),
      buatAkun({
        id: 'lama-ada-kelas',
        keanggotaanKelas: [{ id: 'anggota-1' }],
      }),
    ];
    const prisma = {
      user: {
        findMany: jest.fn(async (args: Record<string, any>) =>
          evaluasi(data, args).map((akun) => ({ id: akun.id })),
        ),
        deleteMany: jest.fn(async (args: Record<string, any>) => {
          const ids: string[] = evaluasi(data, args).map((akun) => akun.id);
          for (let i = data.length - 1; i >= 0; i--) {
            if (ids.includes(data[i].id)) data.splice(i, 1);
          }
          return { count: ids.length };
        }),
      },
    };
    const service = new AkunKedaluwarsaService(
      prisma as unknown as PrismaService,
    );

    const jumlah = await service.bersihkan(sekarang);

    expect(jumlah).toBe(2);
    expect(prisma.user.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        take: 500,
        where: expect.objectContaining({
          emailVerified: false,
          role: { in: [Role.SISWA, Role.GURU] },
          createdAt: { lt: new Date(sekarang.getTime() - 7 * 86400 * 1000) },
          gameScores: { none: {} },
          keanggotaanKelas: { none: {} },
          chatMessages: { none: {} },
        }),
      }),
    );
    expect(data.map((akun) => akun.id).sort()).toEqual(
      [
        'admin-lama',
        'baru-belum',
        'lama-ada-chat',
        'lama-ada-kelas',
        'lama-ada-skor',
        'lama-terverifikasi',
      ].sort(),
    );
  });

  it('membatasi pembersihan maksimal 500 akun per putaran', async () => {
    const data: AkunUji[] = Array.from({ length: 501 }, (_, i) =>
      buatAkun({ id: `akun-${i}` }),
    );
    const prisma = {
      user: {
        findMany: jest.fn(async (args: Record<string, any>) =>
          evaluasi(data, args).map((akun) => ({ id: akun.id })),
        ),
        deleteMany: jest.fn(async (args: Record<string, any>) => {
          const ids: string[] = evaluasi(data, args).map((akun) => akun.id);
          for (let i = data.length - 1; i >= 0; i--) {
            if (ids.includes(data[i].id)) data.splice(i, 1);
          }
          return { count: ids.length };
        }),
      },
    };
    const service = new AkunKedaluwarsaService(
      prisma as unknown as PrismaService,
    );

    const jumlah = await service.bersihkan(sekarang);

    expect(jumlah).toBe(500);
    expect(data).toHaveLength(1);
  });
});
