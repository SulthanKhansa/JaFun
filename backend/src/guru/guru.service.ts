import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { randomInt } from 'node:crypto';
import { getLevel, getLevelLabel } from '../common/level.util';
import { PrismaService } from '../prisma/prisma.service';
import { BuatKelasDto } from './dto/buat-kelas.dto';

const HURUF_KODE = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

@Injectable()
export class GuruService {
  constructor(private readonly prisma: PrismaService) {}

  private buatKodeKelas() {
    let kode = '';
    for (let i = 0; i < 6; i++) {
      kode += HURUF_KODE[randomInt(0, HURUF_KODE.length)];
    }
    return kode;
  }

  /** Kelas milik guru yang sedang login beserta anggota dan kode gabungnya. */
  async kelasSaya(guruId: string) {
    const kelas = await this.prisma.kelasGuru.findMany({
      where: { guruId },
      orderBy: { createdAt: 'desc' },
      include: {
        anggota: {
          orderBy: { joinedAt: 'asc' },
          include: {
            user: {
              select: {
                id: true,
                nama: true,
                kelas: true,
                sekolah: true,
                totalPoin: true,
              },
            },
          },
        },
      },
    });

    return kelas.map((item) => ({
      id: item.id,
      nama: item.nama,
      kode: item.kode,
      createdAt: item.createdAt,
      jumlahSiswa: item.anggota.length,
      siswa: item.anggota.map((anggota) => ({
        id: anggota.user.id,
        nama: anggota.user.nama,
        kelas: anggota.user.kelas,
        sekolah: anggota.user.sekolah,
        totalPoin: anggota.user.totalPoin,
        level: getLevel(anggota.user.totalPoin),
        label: getLevelLabel(anggota.user.totalPoin),
        bergabungSejak: anggota.joinedAt,
      })),
    }));
  }

  /** Membuat kelas baru dengan kode 6 karakter yang unik. */
  async buatKelas(guruId: string, dto: BuatKelasDto) {
    for (let percobaan = 0; percobaan < 8; percobaan++) {
      const kode = this.buatKodeKelas();
      try {
        const kelas = await this.prisma.kelasGuru.create({
          data: { nama: dto.nama, kode, guruId },
        });
        return {
          id: kelas.id,
          nama: kelas.nama,
          kode: kelas.kode,
          createdAt: kelas.createdAt,
          jumlahSiswa: 0,
          siswa: [],
        };
      } catch (error) {
        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          error.code === 'P2002'
        ) {
          continue;
        }
        throw error;
      }
    }
    throw new Error('Gagal membuat kode kelas unik');
  }

  /** Guru hanya boleh melihat siswa yang tergabung di kelas miliknya. */
  private async idSiswaGuru(guruId: string) {
    const anggota = await this.prisma.anggotaKelas.findMany({
      where: { kelas: { guruId } },
      select: { userId: true },
    });
    return anggota.map((item) => item.userId);
  }

  async daftarSiswa(guruId: string, kelas?: string) {
    const siswa = await this.prisma.user.findMany({
      where: {
        role: Role.SISWA,
        keanggotaanKelas: { some: { kelas: { guruId } } },
        ...(kelas ? { kelas } : {}),
      },
      orderBy: [{ kelas: 'asc' }, { nama: 'asc' }],
      select: {
        id: true,
        nama: true,
        nisn: true,
        kelas: true,
        sekolah: true,
        totalPoin: true,
        _count: { select: { badges: true } },
      },
    });

    return siswa.map((item) => ({
      id: item.id,
      nama: item.nama,
      nisn: item.nisn,
      kelas: item.kelas,
      sekolah: item.sekolah,
      totalPoin: item.totalPoin,
      level: getLevel(item.totalPoin),
      label: getLevelLabel(item.totalPoin),
      jumlahLencana: item._count.badges,
    }));
  }

  async detailSiswa(guruId: string, id: string) {
    const siswa = await this.prisma.user.findFirst({
      where: {
        id,
        role: Role.SISWA,
        keanggotaanKelas: { some: { kelas: { guruId } } },
      },
      select: {
        id: true,
        nama: true,
        nisn: true,
        kelas: true,
        sekolah: true,
        totalPoin: true,
        createdAt: true,
        role: true,
      },
    });

    if (!siswa || siswa.role !== Role.SISWA) {
      throw new NotFoundException('Siswa tidak ditemukan');
    }

    const [lencana, skorGame, progres, set] = await Promise.all([
      this.prisma.userBadge.findMany({
        where: { userId: id },
        include: { badge: true },
        orderBy: { earnedAt: 'desc' },
      }),
      this.prisma.gameScore.groupBy({
        by: ['game'],
        where: { userId: id },
        _max: { score: true },
        _count: { _all: true },
      }),
      this.prisma.flashcardProgress.findMany({
        where: { userId: id },
        select: {
          completed: true,
          flashcard: { select: { setId: true } },
        },
      }),
      this.prisma.flashcardSet.findMany({
        where: { resmi: true },
        orderBy: { urutan: 'asc' },
        select: { id: true, judul: true, _count: { select: { cards: true } } },
      }),
    ]);

    const selesaiPerSet = new Map<string, number>();
    for (const item of progres) {
      if (!item.completed) continue;
      const setId = item.flashcard.setId;
      selesaiPerSet.set(setId, (selesaiPerSet.get(setId) ?? 0) + 1);
    }

    return {
      id: siswa.id,
      nama: siswa.nama,
      nisn: siswa.nisn,
      kelas: siswa.kelas,
      sekolah: siswa.sekolah,
      totalPoin: siswa.totalPoin,
      level: getLevel(siswa.totalPoin),
      label: getLevelLabel(siswa.totalPoin),
      createdAt: siswa.createdAt,
      lencana: lencana.map((item) => ({
        kode: item.badge.kode,
        judul: item.badge.judul,
        earnedAt: item.earnedAt,
      })),
      skorGame: skorGame.map((item) => ({
        game: item.game,
        terbaik: item._max.score ?? 0,
        jumlahMain: item._count._all,
      })),
      progresSet: set.map((item) => {
        const total = item._count.cards;
        const selesai = selesaiPerSet.get(item.id) ?? 0;
        return {
          setId: item.id,
          judul: item.judul,
          totalKartu: total,
          selesai,
          persen: total === 0 ? 0 : Math.round((selesai / total) * 100),
        };
      }),
    };
  }

  async daftarKelas(guruId: string) {
    const kelas = await this.prisma.kelasGuru.findMany({
      where: { guruId },
      orderBy: { createdAt: 'asc' },
      include: {
        anggota: {
          select: { user: { select: { totalPoin: true } } },
        },
      },
    });

    return kelas.map((item) => {
      const poin = item.anggota.map((anggota) => anggota.user.totalPoin);
      return {
        kelas: item.nama,
        jumlahSiswa: poin.length,
        rataRataPoin:
          poin.length === 0
            ? 0
            : Math.round(poin.reduce((a, b) => a + b, 0) / poin.length),
        poinTertinggi: poin.length === 0 ? 0 : Math.max(...poin),
      };
    });
  }

  async ringkasan(guruId: string) {
    const awalHari = new Date();
    awalHari.setHours(0, 0, 0, 0);

    const siswaIds = await this.idSiswaGuru(guruId);
    const siswaWhere: Prisma.UserWhereInput = {
      role: Role.SISWA,
      id: { in: siswaIds },
    };
    const userWhere = { userId: { in: siswaIds } };

    const [
      totalSiswa,
      agregat,
      totalSet,
      totalLencana,
      aktifGame,
      aktifBelajar,
      totalKelas,
    ] = await Promise.all([
      this.prisma.user.count({ where: siswaWhere }),
      this.prisma.user.aggregate({
        where: siswaWhere,
        _avg: { totalPoin: true },
        _max: { totalPoin: true },
      }),
      this.prisma.flashcardSet.count({ where: { resmi: true } }),
      this.prisma.userBadge.count({ where: userWhere }),
      this.prisma.gameScore.findMany({
        where: { ...userWhere, createdAt: { gte: awalHari } },
        distinct: ['userId'],
        select: { userId: true },
      }),
      this.prisma.flashcardProgress.findMany({
        where: { ...userWhere, updatedAt: { gte: awalHari } },
        distinct: ['userId'],
        select: { userId: true },
      }),
      this.prisma.kelasGuru.count({ where: { guruId } }),
    ]);

    const aktif = new Set([
      ...aktifGame.map((item) => item.userId),
      ...aktifBelajar.map((item) => item.userId),
    ]);

    return {
      totalSiswa,
      totalKelas,
      rataRataPoin: Math.round(agregat._avg.totalPoin ?? 0),
      poinTertinggi: agregat._max.totalPoin ?? 0,
      totalSet,
      totalLencanaDiberikan: totalLencana,
      siswaAktifHariIni: aktif.size,
      tanggal: awalHari.toISOString(),
    };
  }
}
