import { BadRequestException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import {
  MAKS_JUMLAH_MATERI_GURU,
  MAKS_TOTAL_UKURAN_GURU,
  MateriService,
  type BerkasUnggahan,
} from './materi.service';

function berkasPdf(
  isi: Buffer = Buffer.from('%PDF-1.4 isi'),
  ukuran = isi.length,
): BerkasUnggahan {
  return {
    originalname: 'modul.pdf',
    mimetype: 'application/pdf',
    size: ukuran,
    buffer: isi,
  };
}

function buatPrisma() {
  return {
    material: {
      count: jest.fn().mockResolvedValue(0),
      aggregate: jest.fn().mockResolvedValue({ _sum: { ukuran: 0 } }),
      create: jest.fn().mockResolvedValue({
        id: 1,
        judul: 'Modul',
        deskripsi: '',
        fileName: 'modul.pdf',
        ukuran: 13,
        createdAt: new Date(),
        kelasId: 'kelas-1',
        kelas: { nama: '6A' },
      }),
    },
  };
}

describe('MateriService kuota guru', () => {
  let prisma: ReturnType<typeof buatPrisma>;
  let service: MateriService;

  beforeEach(() => {
    prisma = buatPrisma();
    service = new MateriService(prisma as unknown as PrismaService);
  });

  it('menolak unggahan ke-31 milik guru', async () => {
    prisma.material.count.mockResolvedValue(MAKS_JUMLAH_MATERI_GURU);
    await expect(
      service.create('Modul 31', '', berkasPdf(), {
        ownerId: 'guru-1',
        kelasId: 'kelas-1',
        role: Role.GURU,
      }),
    ).rejects.toBeInstanceOf(BadRequestException);
    expect(prisma.material.count).toHaveBeenCalledWith({
      where: { ownerId: 'guru-1' },
    });
    expect(prisma.material.create).not.toHaveBeenCalled();
  });

  it('menolak bila total ukuran materi guru melebihi 150 MB', async () => {
    prisma.material.aggregate.mockResolvedValue({
      _sum: { ukuran: MAKS_TOTAL_UKURAN_GURU - 5 },
    });
    const file = berkasPdf();
    await expect(
      service.create('Modul', '', file, {
        ownerId: 'guru-1',
        kelasId: 'kelas-1',
        role: Role.GURU,
      }),
    ).rejects.toThrow(/150 MB/);
    expect(prisma.material.create).not.toHaveBeenCalled();
  });

  it('menolak berkas bukan PDF walau mimetype application/pdf', async () => {
    const palsu = berkasPdf(Buffer.from('bukan pdf sama sekali'));
    await expect(
      service.create('Modul', '', palsu, {
        ownerId: 'guru-1',
        kelasId: 'kelas-1',
        role: Role.GURU,
      }),
    ).rejects.toThrow(/bukan PDF/);
    expect(prisma.material.count).not.toHaveBeenCalled();
    expect(prisma.material.create).not.toHaveBeenCalled();
  });

  it('menerima PDF valid dari guru yang masih dalam kuota', async () => {
    const hasil = await service.create('Modul', 'Deskripsi', berkasPdf(), {
      ownerId: 'guru-1',
      kelasId: 'kelas-1',
      role: Role.GURU,
    });
    expect(prisma.material.count).toHaveBeenCalledWith({
      where: { ownerId: 'guru-1' },
    });
    expect(prisma.material.create).toHaveBeenCalledTimes(1);
    expect(hasil.id).toBe(1);
  });

  it('ADMIN dikecualikan dari kuota jumlah dan total ukuran', async () => {
    prisma.material.count.mockResolvedValue(999);
    prisma.material.aggregate.mockResolvedValue({
      _sum: { ukuran: MAKS_TOTAL_UKURAN_GURU * 10 },
    });
    const hasil = await service.create('Modul Admin', '', berkasPdf(), {
      ownerId: 'admin-1',
      kelasId: null,
      role: Role.ADMIN,
    });
    expect(prisma.material.count).not.toHaveBeenCalled();
    expect(prisma.material.aggregate).not.toHaveBeenCalled();
    expect(hasil.id).toBe(1);
  });
});
