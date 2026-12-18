import { Injectable, NotFoundException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { BadgesService } from '../badges/badges.service';
import {
  getLevel,
  getLevelLabel,
  getPoinSampaiLevelBerikutnya,
} from '../common/level.util';
import { PrismaService } from '../prisma/prisma.service';
import { GabungKelasDto } from './dto/gabung-kelas.dto';
import { UpdateSiswaDto } from './dto/update-siswa.dto';

@Injectable()
export class SiswaService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly badges: BadgesService,
  ) {}

  async getProfile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: {
        keanggotaanKelas: {
          include: {
            kelas: {
              include: {
                guru: { select: { nama: true, sekolah: true } },
              },
            },
          },
        },
      },
    });
    if (!user || user.role !== Role.SISWA) {
      throw new NotFoundException('Siswa tidak ditemukan');
    }

    const [jumlahLencana, kehadiran] = await Promise.all([
      this.prisma.userBadge.count({ where: { userId } }),
      this.countKehadiran(userId),
    ]);

    const anggota = user.keanggotaanKelas;
    const kelasDiikuti = anggota.map((item) => ({
      id: item.kelas.id,
      nama: item.kelas.nama,
      kode: item.kelas.kode,
      namaGuru: item.kelas.guru.nama,
      sekolahGuru: item.kelas.guru.sekolah,
      bergabungSejak: item.joinedAt,
    }));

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
      kelasDiikuti,
      kelasAktif: kelasDiikuti[0] ?? null,
      createdAt: user.createdAt,
    };
  }

  /** Misi harian yang sama sepanjang hari (WIB) dan berganti tiap tanggal. */
  async misiHarian(userId: string) {
    await this.ensureSiswa(userId);

    const sekarang = new Date();
    const wib = new Date(sekarang.getTime() + 7 * 60 * 60 * 1000);
    const awalHariWib = Date.UTC(
      wib.getUTCFullYear(),
      wib.getUTCMonth(),
      wib.getUTCDate(),
    );
    const awalHari = new Date(awalHariWib - 7 * 60 * 60 * 1000);
    const tanggal = `${wib.getUTCFullYear()}-${String(
      wib.getUTCMonth() + 1,
    ).padStart(2, '0')}-${String(wib.getUTCDate()).padStart(2, '0')}`;

    const [skorHariIni, kartuHariIni] = await Promise.all([
      this.prisma.gameScore.groupBy({
        by: ['game'],
        where: { userId, createdAt: { gte: awalHari } },
        _count: { _all: true },
      }),
      this.prisma.flashcardProgress.count({
        where: { userId, updatedAt: { gte: awalHari } },
      }),
    ]);

    const jumlahGame = new Map<string, number>();
    let totalGame = 0;
    for (const item of skorHariIni) {
      jumlahGame.set(item.game, item._count._all);
      totalGame += item._count._all;
    }

    const kumpulan = [
      {
        id: 'flashcard-1',
        judul: 'Selesaikan 1 Uji Flashcard',
        poin: 20,
        ikon: 'style',
        jenis: 'flashcard',
        target: 1,
      },
      {
        id: 'ketapel-1',
        judul: 'Main Ketapel Aksara 1x',
        poin: 15,
        ikon: 'sports_esports',
        jenis: 'game',
        game: 'KETAPEL',
        target: 1,
      },
      {
        id: 'tulis-1',
        judul: 'Tulis Aksara hari ini',
        poin: 15,
        ikon: 'edit',
        jenis: 'game',
        game: 'TULIS_AKSARA',
        target: 1,
      },
      {
        id: 'blockblast-1',
        judul: 'Main Block Blast 1x',
        poin: 15,
        ikon: 'grid',
        jenis: 'game',
        game: 'BLOCK_BLAST',
        target: 1,
      },
      {
        id: 'flashcard-5',
        judul: 'Latihan 5 kartu hari ini',
        poin: 25,
        ikon: 'menu_book',
        jenis: 'flashcard',
        target: 5,
      },
      {
        id: 'game-1',
        judul: 'Main minigame apa saja 1x',
        poin: 10,
        ikon: 'sports_esports',
        jenis: 'game_apa_saja',
        target: 1,
      },
    ] as const;

    const indeksHari = Math.floor(awalHariWib / (24 * 60 * 60 * 1000));
    const mulai = indeksHari % kumpulan.length;
    const dipilih = [0, 1, 2].map((i) => kumpulan[(mulai + i) % kumpulan.length]);

    const misi = dipilih.map((item) => {
      let jumlah = 0;
      if (item.jenis === 'flashcard') {
        jumlah = kartuHariIni;
      } else if (item.jenis === 'game_apa_saja') {
        jumlah = totalGame;
      } else if (item.jenis === 'game') {
        jumlah = jumlahGame.get(item.game) ?? 0;
      }
      return {
        id: item.id,
        judul: item.judul,
        poin: item.poin,
        ikon: item.ikon,
        selesai: jumlah >= item.target,
      };
    });

    const selesai = misi.filter((item) => item.selesai).length;
    return { tanggal, selesai, total: misi.length, misi };
  }

  /** Siswa bergabung ke kelas yang dibuat guru memakai kode 6 karakter. */
  async gabungKelas(userId: string, dto: GabungKelasDto) {
    await this.ensureSiswa(userId);

    const kode = dto.kode.toUpperCase();
    const kelas = await this.prisma.kelasGuru.findUnique({
      where: { kode },
      include: { guru: { select: { nama: true, sekolah: true } } },
    });
    if (!kelas) {
      throw new NotFoundException(
        'Kode kelas tidak ditemukan. Periksa lagi kode dari gurumu.',
      );
    }

    const sudahAnggota = await this.prisma.anggotaKelas.findUnique({
      where: {
        userId_kelasId: { userId, kelasId: kelas.id },
      },
    });

    if (sudahAnggota) {
      return {
        pesan: `Kamu sudah tergabung di kelas ${kelas.nama}.`,
        sudahTergabung: true,
        kelas: {
          id: kelas.id,
          nama: kelas.nama,
          kode: kelas.kode,
          namaGuru: kelas.guru.nama,
          sekolahGuru: kelas.guru.sekolah,
        },
      };
    }

    await this.prisma.$transaction([
      this.prisma.anggotaKelas.create({
        data: { userId, kelasId: kelas.id },
      }),
      this.prisma.user.update({
        where: { id: userId },
        data: { kelas: kelas.nama },
      }),
    ]);

    return {
      pesan: `Berhasil bergabung ke kelas ${kelas.nama}!`,
      sudahTergabung: false,
      kelas: {
        id: kelas.id,
        nama: kelas.nama,
        kode: kelas.kode,
        namaGuru: kelas.guru.nama,
        sekolahGuru: kelas.guru.sekolah,
      },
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
