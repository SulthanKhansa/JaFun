import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { BadgesService } from '../badges/badges.service';
import { PrismaService } from '../prisma/prisma.service';
import { ProgressFlashcardDto } from './dto/progress-flashcard.dto';
import { KartuDto, SimpanSetDto } from './dto/simpan-set.dto';

const POIN_PER_KARTU = 10;

interface Pengguna {
  sub: string;
  role: Role;
}

@Injectable()
export class FlashcardService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly badges: BadgesService,
  ) {}

  /** Set resmi + set milik sendiri. Admin melihat semuanya. */
  async list(user: Pengguna) {
    const where: Prisma.FlashcardSetWhereInput =
      user.role === Role.ADMIN
        ? {}
        : {
            OR: [
              { resmi: true },
              { ownerId: user.sub },
              { kelas: { anggota: { some: { userId: user.sub } } } },
            ],
          };

    const sets = await this.prisma.flashcardSet.findMany({
      where,
      orderBy: [{ resmi: 'desc' }, { urutan: 'asc' }, { createdAt: 'asc' }],
      include: {
        owner: { select: { nama: true } },
        kelas: { select: { nama: true } },
        cards: { select: { id: true } },
      },
    });

    const setId = sets.map((set) => set.id);
    const selesai =
      setId.length === 0
        ? []
        : await this.prisma.flashcardProgress.findMany({
            where: {
              userId: user.sub,
              completed: true,
              flashcard: { setId: { in: setId } },
            },
            select: { flashcard: { select: { setId: true } } },
          });

    const selesaiPerSet = new Map<string, number>();
    for (const item of selesai) {
      const id = item.flashcard.setId;
      selesaiPerSet.set(id, (selesaiPerSet.get(id) ?? 0) + 1);
    }

    return sets.map((set) => {
      const total = set.cards.length;
      const sudah = selesaiPerSet.get(set.id) ?? 0;
      return {
        id: set.id,
        judul: set.judul,
        deskripsi: set.deskripsi,
        jumlahKartu: total,
        selesai: sudah,
        persen: total === 0 ? 0 : Math.round((sudah / total) * 100),
        resmi: set.resmi,
        pemilik: set.owner?.nama ?? 'JaFun',
        milikSaya: set.ownerId === user.sub,
        kelasId: set.kelasId,
        kelasNama: set.kelas?.nama ?? null,
      };
    });
  }

  async detail(user: Pengguna, id: string) {
    const set = await this.prisma.flashcardSet.findUnique({
      where: { id },
      include: {
        owner: { select: { nama: true } },
        kelas: { select: { nama: true } },
        cards: {
          orderBy: { urutan: 'asc' },
          include: {
            progress: {
              where: { userId: user.sub },
              select: { completed: true, correct: true, wrong: true },
            },
          },
        },
      },
    });

    if (!set) throw new NotFoundException('Set flashcard tidak ditemukan');
    await this.pastikanBolehLihat(user, set);

    const kartu = set.cards.map((item) => {
      const progres = item.progress[0];
      return {
        id: item.id,
        depan: item.depan,
        belakang: item.belakang,
        urutan: item.urutan,
        completed: progres?.completed ?? false,
        correct: progres?.correct ?? 0,
        wrong: progres?.wrong ?? 0,
      };
    });

    const selesai = kartu.filter((item) => item.completed).length;
    const total = kartu.length;

    return {
      id: set.id,
      judul: set.judul,
      deskripsi: set.deskripsi,
      resmi: set.resmi,
      pemilik: set.owner?.nama ?? 'JaFun',
      milikSaya: set.ownerId === user.sub,
      kelasId: set.kelasId,
      kelasNama: set.kelas?.nama ?? null,
      jumlahKartu: total,
      selesai,
      persen: total === 0 ? 0 : Math.round((selesai / total) * 100),
      kartu,
    };
  }

  /** Membuat set pribadi milik pengguna, opsional untuk kelas guru. */
  async create(user: Pengguna, dto: SimpanSetDto) {
    const kartu = this.rapikanKartu(dto.kartu);
    if (dto.kelasId) {
      await this.pastikanKelasBolehDipakai(user, dto.kelasId);
    }

    const set = await this.prisma.flashcardSet.create({
      data: {
        judul: dto.judul,
        deskripsi: dto.deskripsi ?? '',
        ownerId: user.sub,
        kelasId: dto.kelasId || null,
        resmi: false,
        cards: {
          create: kartu.map((item, index) => ({
            depan: item.depan,
            belakang: item.belakang,
            urutan: index + 1,
          })),
        },
      },
      select: { id: true },
    });

    return this.detail(user, set.id);
  }

  async update(user: Pengguna, id: string, dto: SimpanSetDto) {
    const set = await this.prisma.flashcardSet.findUnique({ where: { id } });
    if (!set) throw new NotFoundException('Set flashcard tidak ditemukan');
    this.pastikanBolehUbah(user, set);
    if (dto.kelasId) {
      await this.pastikanKelasBolehDipakai(user, dto.kelasId);
    }

    return this.simpanPerubahan(id, dto);
  }

  async remove(user: Pengguna, id: string) {
    const set = await this.prisma.flashcardSet.findUnique({ where: { id } });
    if (!set) throw new NotFoundException('Set flashcard tidak ditemukan');
    this.pastikanBolehUbah(user, set);

    await this.prisma.flashcardSet.delete({ where: { id } });
    return { pesan: 'Set flashcard dihapus' };
  }

  async updateProgress(userId: string, dto: ProgressFlashcardDto) {
    const kartu = await this.prisma.flashcard.findUnique({
      where: { id: dto.flashcardId },
      select: { id: true },
    });
    if (!kartu) {
      throw new NotFoundException('Kartu tidak ditemukan');
    }

    const existing = await this.prisma.flashcardProgress.findUnique({
      where: {
        userId_flashcardId: { userId, flashcardId: dto.flashcardId },
      },
    });

    const baruSelesai = dto.benar && !existing?.completed;
    const poinDidapat = baruSelesai ? POIN_PER_KARTU : 0;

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
              flashcardId: dto.flashcardId,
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
      flashcardId: dto.flashcardId,
      completed: updated.progress.completed,
      correct: updated.progress.correct,
      wrong: updated.progress.wrong,
      poinDidapat,
      totalPoin: updated.totalPoin,
      lencanaBaru,
    };
  }

  // ---------- Khusus dashboard admin ----------

  async listAll() {
    const sets = await this.prisma.flashcardSet.findMany({
      orderBy: [{ resmi: 'desc' }, { createdAt: 'desc' }],
      include: {
        owner: { select: { nama: true, email: true } },
        cards: { select: { id: true } },
      },
    });

    return sets.map((set) => ({
      id: set.id,
      judul: set.judul,
      deskripsi: set.deskripsi,
      resmi: set.resmi,
      pemilik: set.owner?.nama ?? 'JaFun',
      emailPemilik: set.owner?.email ?? null,
      jumlahKartu: set.cards.length,
      createdAt: set.createdAt,
    }));
  }

  async detailAdmin(id: string) {
    const set = await this.prisma.flashcardSet.findUnique({
      where: { id },
      include: {
        owner: { select: { nama: true } },
        cards: { orderBy: { urutan: 'asc' } },
      },
    });
    if (!set) throw new NotFoundException('Set flashcard tidak ditemukan');

    return {
      id: set.id,
      judul: set.judul,
      deskripsi: set.deskripsi,
      resmi: set.resmi,
      pemilik: set.owner?.nama ?? 'JaFun',
      jumlahKartu: set.cards.length,
      kartu: set.cards.map((item) => ({
        id: item.id,
        depan: item.depan,
        belakang: item.belakang,
        urutan: item.urutan,
      })),
    };
  }

  async createOfficial(dto: SimpanSetDto) {
    const kartu = this.rapikanKartu(dto.kartu);

    const set = await this.prisma.flashcardSet.create({
      data: {
        judul: dto.judul,
        deskripsi: dto.deskripsi ?? '',
        resmi: true,
        cards: {
          create: kartu.map((item, index) => ({
            depan: item.depan,
            belakang: item.belakang,
            urutan: index + 1,
          })),
        },
      },
      select: { id: true },
    });

    return this.detailAdmin(set.id);
  }

  async updateAsAdmin(id: string, dto: SimpanSetDto) {
    const set = await this.prisma.flashcardSet.findUnique({ where: { id } });
    if (!set) throw new NotFoundException('Set flashcard tidak ditemukan');
    return this.simpanPerubahan(id, dto);
  }

  async removeAsAdmin(id: string) {
    const set = await this.prisma.flashcardSet.findUnique({ where: { id } });
    if (!set) throw new NotFoundException('Set flashcard tidak ditemukan');
    await this.prisma.flashcardSet.delete({ where: { id } });
    return { pesan: 'Set flashcard dihapus' };
  }

  // ---------- Internal ----------

  private async simpanPerubahan(id: string, dto: SimpanSetDto) {
    const kartu = this.rapikanKartu(dto.kartu);

    await this.prisma.$transaction(async (tx) => {
      await tx.flashcardSet.update({
        where: { id },
        data: {
          judul: dto.judul,
          deskripsi: dto.deskripsi ?? '',
          ...(dto.kelasId ? { kelasId: dto.kelasId } : {}),
        },
      });

      const existing = await tx.flashcard.findMany({
        where: { setId: id },
        select: { id: true, depan: true },
      });
      const byDepan = new Map(existing.map((item) => [item.depan, item.id]));
      const depanBaru = new Set(kartu.map((item) => item.depan));

      for (let i = 0; i < kartu.length; i++) {
        const item = kartu[i];
        const kartuId = byDepan.get(item.depan);
        if (kartuId) {
          await tx.flashcard.update({
            where: { id: kartuId },
            data: { belakang: item.belakang, urutan: i + 1 },
          });
        } else {
          await tx.flashcard.create({
            data: {
              setId: id,
              depan: item.depan,
              belakang: item.belakang,
              urutan: i + 1,
            },
          });
        }
      }

      const dihapus = existing
        .filter((item) => !depanBaru.has(item.depan))
        .map((item) => item.id);
      if (dihapus.length > 0) {
        await tx.flashcard.deleteMany({ where: { id: { in: dihapus } } });
      }
    });

    return this.detailAdmin(id);
  }

  /** Buang kartu duplikat dan kartu kosong sebelum disimpan. */
  private rapikanKartu(kartu: KartuDto[]) {
    const unik = new Map<string, KartuDto>();
    for (const item of kartu) {
      const depan = item.depan.trim();
      const belakang = item.belakang.trim();
      if (!depan || !belakang) continue;
      if (unik.has(depan)) {
        throw new ConflictException(
          `Kartu "${depan}" muncul lebih dari sekali`,
        );
      }
      unik.set(depan, { depan, belakang });
    }

    const hasil = [...unik.values()];
    if (hasil.length === 0) {
      throw new ConflictException('Set harus punya minimal satu kartu');
    }
    return hasil;
  }

  private async pastikanBolehLihat(
    user: Pengguna,
    set: {
      ownerId: string | null;
      resmi: boolean;
      kelasId: string | null;
    },
  ) {
    if (user.role === Role.ADMIN) return;
    if (set.resmi || set.ownerId === user.sub) return;
    if (set.kelasId) {
      const anggota = await this.prisma.anggotaKelas.findUnique({
        where: {
          userId_kelasId: { userId: user.sub, kelasId: set.kelasId },
        },
        select: { id: true },
      });
      if (anggota) return;
    }
    throw new ForbiddenException('Kamu tidak punya akses ke set ini');
  }

  /** Guru hanya boleh menautkan set ke kelas miliknya sendiri. */
  private async pastikanKelasBolehDipakai(user: Pengguna, kelasId: string) {
    const kelas = await this.prisma.kelasGuru.findUnique({
      where: { id: kelasId },
      select: { guruId: true },
    });
    if (!kelas) {
      throw new NotFoundException('Kelas tidak ditemukan');
    }
    if (user.role !== Role.ADMIN && kelas.guruId !== user.sub) {
      throw new ForbiddenException('Kelas ini bukan milikmu');
    }
  }

  private pastikanBolehUbah(
    user: Pengguna,
    set: { ownerId: string | null; resmi: boolean },
  ) {
    if (user.role === Role.ADMIN) return;
    if (!set.resmi && set.ownerId === user.sub) return;
    throw new ForbiddenException('Kamu tidak bisa mengubah set ini');
  }
}
