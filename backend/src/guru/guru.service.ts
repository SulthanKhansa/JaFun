import { Injectable, NotFoundException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { getLevel, getLevelLabel } from '../common/level.util';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class GuruService {
  constructor(private readonly prisma: PrismaService) {}

  async daftarSiswa(kelas?: string) {
    const siswa = await this.prisma.user.findMany({
      where: { role: Role.SISWA, ...(kelas ? { kelas } : {}) },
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

  async detailSiswa(id: string) {
    const siswa = await this.prisma.user.findUnique({
      where: { id },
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

    const [lencana, skorGame, progres, modul] = await Promise.all([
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
          aksara: { select: { modulId: true } },
        },
      }),
      this.prisma.module.findMany({
        orderBy: { urutan: 'asc' },
        select: { id: true, judul: true, _count: { select: { aksara: true } } },
      }),
    ]);

    const selesaiPerModul = new Map<number, number>();
    for (const item of progres) {
      if (!item.completed) continue;
      const modulId = item.aksara.modulId;
      selesaiPerModul.set(modulId, (selesaiPerModul.get(modulId) ?? 0) + 1);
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
      progresModul: modul.map((item) => {
        const total = item._count.aksara;
        const selesai = selesaiPerModul.get(item.id) ?? 0;
        return {
          modulId: item.id,
          judul: item.judul,
          totalAksara: total,
          selesai,
          persen: total === 0 ? 0 : Math.round((selesai / total) * 100),
        };
      }),
    };
  }

  async daftarKelas() {
    const kelas = await this.prisma.user.groupBy({
      by: ['kelas'],
      where: { role: Role.SISWA, kelas: { not: null } },
      _count: { _all: true },
      _avg: { totalPoin: true },
      _max: { totalPoin: true },
      orderBy: { kelas: 'asc' },
    });

    return kelas.map((item) => ({
      kelas: item.kelas,
      jumlahSiswa: item._count._all,
      rataRataPoin: Math.round(item._avg.totalPoin ?? 0),
      poinTertinggi: item._max.totalPoin ?? 0,
    }));
  }

  async ringkasan() {
    const awalHari = new Date();
    awalHari.setHours(0, 0, 0, 0);

    const [totalSiswa, agregat, totalModul, totalLencana, aktifGame, aktifBelajar] =
      await Promise.all([
        this.prisma.user.count({ where: { role: Role.SISWA } }),
        this.prisma.user.aggregate({
          where: { role: Role.SISWA },
          _avg: { totalPoin: true },
          _max: { totalPoin: true },
        }),
        this.prisma.module.count(),
        this.prisma.userBadge.count(),
        this.prisma.gameScore.findMany({
          where: { createdAt: { gte: awalHari } },
          distinct: ['userId'],
          select: { userId: true },
        }),
        this.prisma.flashcardProgress.findMany({
          where: { updatedAt: { gte: awalHari } },
          distinct: ['userId'],
          select: { userId: true },
        }),
      ]);

    const aktif = new Set([
      ...aktifGame.map((item) => item.userId),
      ...aktifBelajar.map((item) => item.userId),
    ]);

    const kelas = await this.prisma.user.findMany({
      where: { role: Role.SISWA, kelas: { not: null } },
      distinct: ['kelas'],
      select: { kelas: true },
    });

    return {
      totalSiswa,
      totalKelas: kelas.length,
      rataRataPoin: Math.round(agregat._avg.totalPoin ?? 0),
      poinTertinggi: agregat._max.totalPoin ?? 0,
      totalModul,
      totalLencanaDiberikan: totalLencana,
      siswaAktifHariIni: aktif.size,
      tanggal: awalHari.toISOString(),
    };
  }
}
