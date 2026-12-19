import {
  Injectable,
  Logger,
  OnApplicationBootstrap,
  OnModuleDestroy,
} from '@nestjs/common';
import { Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

const UMUR_MINIMAL_MS = 7 * 24 * 60 * 60 * 1000;
const JEDA_BERSIH_MS = 24 * 60 * 60 * 1000;
const BATAS_PER_PUTARAN = 500;

/**
 * Menghapus akun SISWA/GURU yang belum terverifikasi email lebih dari 7 hari
 * dan tidak punya data belajar apa pun. Dijalankan saat start lalu tiap 24 jam;
 * tidak pernah berjalan di jalur permintaan pengguna. Log hanya berisi jumlah.
 */
@Injectable()
export class AkunKedaluwarsaService
  implements OnApplicationBootstrap, OnModuleDestroy
{
  private readonly logger = new Logger(AkunKedaluwarsaService.name);
  private timer?: NodeJS.Timeout;

  constructor(private readonly prisma: PrismaService) {}

  onApplicationBootstrap() {
    // Jalankan sekali saat start (tanpa menunggu 24 jam pertama).
    void this.bersihkan().catch((error) => {
      this.logger.error(
        `Pembersihan akun belum terverifikasi gagal: ${
          error instanceof Error ? error.message : String(error)
        }`,
      );
    });
    this.timer = setInterval(() => {
      void this.bersihkan().catch((error) => {
        this.logger.error(
          `Pembersihan akun belum terverifikasi gagal: ${
            error instanceof Error ? error.message : String(error)
          }`,
        );
      });
    }, JEDA_BERSIH_MS);
    this.timer.unref?.();
  }

  onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
  }

  async bersihkan(sekarang: Date = new Date()): Promise<number> {
    const batas = new Date(sekarang.getTime() - UMUR_MINIMAL_MS);
    const kandidat = await this.prisma.user.findMany({
      where: {
        emailVerified: false,
        role: { in: [Role.SISWA, Role.GURU] },
        createdAt: { lt: batas },
        gameScores: { none: {} },
        keanggotaanKelas: { none: {} },
        chatMessages: { none: {} },
        progress: { none: {} },
        sets: { none: {} },
        badges: { none: {} },
        kelasDiajar: { none: {} },
        materiDiunggah: { none: {} },
      },
      select: { id: true },
      take: BATAS_PER_PUTARAN,
    });

    if (kandidat.length === 0) return 0;

    const hasil = await this.prisma.user.deleteMany({
      where: {
        id: { in: kandidat.map((item) => item.id) },
        emailVerified: false,
        role: { in: [Role.SISWA, Role.GURU] },
      },
    });
    this.logger.log(
      `Membersihkan ${hasil.count} akun belum terverifikasi yang kedaluwarsa.`,
    );
    return hasil.count;
  }
}
