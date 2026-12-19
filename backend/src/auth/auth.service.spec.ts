import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { OtpTujuan, Prisma, Role, type User } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { OAuth2Client } from 'google-auth-library';
import { MailService } from '../mail/mail.service';
import { PrismaService } from '../prisma/prisma.service';
import { AuthService } from './auth.service';

const PESAN_LUPA = 'Jika email terdaftar, kode reset sudah dikirim ke email kamu.';
const PESAN_RESET_GAGAL = 'Kode reset tidak valid atau sudah kedaluwarsa.';
const PESAN_AKUN_GOOGLE =
  'Akun ini masuk lewat Google. Gunakan tombol Masuk dengan Google atau atur kata sandi lewat Lupa kata sandi.';

interface OtpUji {
  id: string;
  userId: string;
  codeHash: string;
  tujuan: OtpTujuan;
  percobaan: number;
  expiresAt: Date;
  usedAt: Date | null;
  createdAt: Date;
}

function buatUser(override: Partial<User> = {}): User {
  const sekarang = new Date();
  return {
    id: 'user-1',
    nama: 'Budi Siswa',
    email: 'budi@contoh.com',
    nisn: null,
    sekolah: null,
    kelas: null,
    passwordHash: null,
    passwordChangedAt: null,
    emailVerified: true,
    role: Role.SISWA,
    totalPoin: 0,
    createdAt: sekarang,
    updatedAt: sekarang,
    ...override,
  };
}

function buatOtp(override: Partial<OtpUji> = {}): OtpUji {
  const sekarang = new Date();
  return {
    id: 'otp-1',
    userId: 'user-1',
    codeHash: bcrypt.hashSync('123456', 4),
    tujuan: OtpTujuan.RESET,
    percobaan: 0,
    expiresAt: new Date(sekarang.getTime() + 10 * 60 * 1000),
    usedAt: null,
    createdAt: sekarang,
    ...override,
  };
}

function buatPrismaMock() {
  return {
    user: {
      findUnique: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    otpCode: {
      findFirst: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
      delete: jest.fn(),
    },
    $transaction: jest.fn(async (ops: Array<Promise<unknown>>) =>
      Promise.all(ops),
    ),
  };
}

function pasangOtpPrisma(prisma: ReturnType<typeof buatPrismaMock>, daftar: OtpUji[]) {
  prisma.otpCode.findFirst.mockImplementation(
    async (args: {
      where?: {
        userId?: string;
        tujuan?: OtpTujuan;
        usedAt?: Date | null;
        expiresAt?: { gt?: Date };
      };
    }) => {
      const where = args?.where ?? {};
      const hasil = daftar
        .filter((otp) => {
          if (where.userId && otp.userId !== where.userId) return false;
          if (where.tujuan && otp.tujuan !== where.tujuan) return false;
          if (where.usedAt === null && otp.usedAt !== null) return false;
          if (
            where.expiresAt?.gt &&
            otp.expiresAt.getTime() <= where.expiresAt.gt.getTime()
          ) {
            return false;
          }
          return true;
        })
        .sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime());
      return hasil[0] ?? null;
    },
  );

  prisma.otpCode.update.mockImplementation(
    async (args: { where: { id: string }; data: Partial<OtpUji> }) => {
      const otp = daftar.find((item) => item.id === args.where.id);
      if (!otp) throw new Error('otp tidak ditemukan');
      Object.assign(otp, args.data);
      return otp;
    },
  );
}

describe('AuthService', () => {
  let prisma: ReturnType<typeof buatPrismaMock>;
  let jwt: { signAsync: jest.Mock };
  let mail: { kirimOtp: jest.Mock; kirimKodeReset: jest.Mock };
  let service: AuthService;
  const envAwal = process.env.GOOGLE_CLIENT_ID;

  beforeEach(() => {
    prisma = buatPrismaMock();
    jwt = { signAsync: jest.fn().mockResolvedValue('token-uji') };
    mail = {
      kirimOtp: jest.fn().mockResolvedValue(undefined),
      kirimKodeReset: jest.fn().mockResolvedValue(undefined),
    };
    service = new AuthService(
      prisma as unknown as PrismaService,
      jwt as unknown as JwtService,
      mail as unknown as MailService,
    );
  });

  afterEach(() => {
    jest.restoreAllMocks();
    if (envAwal === undefined) {
      delete process.env.GOOGLE_CLIENT_ID;
    } else {
      process.env.GOOGLE_CLIENT_ID = envAwal;
    }
  });

  describe('lupaPassword', () => {
    it('selalu membalas pesan netral untuk email tidak terdaftar tanpa mengirim email', async () => {
      prisma.user.findUnique.mockResolvedValue(null);

      const hasil = await service.lupaPassword({
        email: 'tidakada@contoh.com',
      });

      expect(hasil).toEqual({ message: PESAN_LUPA });
      expect(prisma.otpCode.create).not.toHaveBeenCalled();
      expect(mail.kirimKodeReset).not.toHaveBeenCalled();
    });

    it('tidak membuat kode untuk akun admin', async () => {
      prisma.user.findUnique.mockResolvedValue(
        buatUser({ role: Role.ADMIN, email: 'admin@contoh.com' }),
      );

      const hasil = await service.lupaPassword({ email: 'admin@contoh.com' });

      expect(hasil).toEqual({ message: PESAN_LUPA });
      expect(prisma.otpCode.create).not.toHaveBeenCalled();
      expect(mail.kirimKodeReset).not.toHaveBeenCalled();
    });

    it('membuat kode RESET 6 digit, menyimpan hash, dan mengirim email reset', async () => {
      const user = buatUser();
      prisma.user.findUnique.mockResolvedValue(user);
      prisma.otpCode.findFirst.mockResolvedValue(null);
      prisma.otpCode.count.mockResolvedValue(0);
      prisma.otpCode.create.mockImplementation(
        async (args: { data: Record<string, unknown> }) => ({
          id: 'otp-baru',
          ...args.data,
        }),
      );

      const hasil = await service.lupaPassword({ email: '  BUDI@contoh.com ' });

      expect(hasil).toEqual({ message: PESAN_LUPA });
      expect(prisma.otpCode.create).toHaveBeenCalledTimes(1);
      const data = prisma.otpCode.create.mock.calls[0][0].data as {
        userId: string;
        codeHash: string;
        tujuan: OtpTujuan;
        expiresAt: Date;
      };
      expect(data.userId).toBe(user.id);
      expect(data.tujuan).toBe(OtpTujuan.RESET);
      expect(data.expiresAt.getTime()).toBeGreaterThan(Date.now() + 9 * 60 * 1000);
      expect(data.expiresAt.getTime()).toBeLessThanOrEqual(
        Date.now() + 10 * 60 * 1000 + 1000,
      );

      expect(mail.kirimKodeReset).toHaveBeenCalledTimes(1);
      const [to, nama, kode] = mail.kirimKodeReset.mock.calls[0] as [
        string,
        string,
        string,
      ];
      expect(to).toBe('budi@contoh.com');
      expect(nama).toBe(user.nama);
      expect(kode).toMatch(/^\d{6}$/);
      expect(data.codeHash).not.toBe(kode);
      expect(await bcrypt.compare(kode, data.codeHash)).toBe(true);
    });

    it('tidak mengirim kode baru bila masih dalam jeda 60 detik', async () => {
      prisma.user.findUnique.mockResolvedValue(buatUser());
      prisma.otpCode.findFirst.mockResolvedValue({
        createdAt: new Date(Date.now() - 30_000),
      });
      prisma.otpCode.count.mockResolvedValue(1);

      const hasil = await service.lupaPassword({ email: 'budi@contoh.com' });

      expect(hasil).toEqual({ message: PESAN_LUPA });
      expect(prisma.otpCode.create).not.toHaveBeenCalled();
      expect(mail.kirimKodeReset).not.toHaveBeenCalled();
    });

    it('tidak mengirim kode baru bila sudah 5 kode dalam 1 jam terakhir', async () => {
      prisma.user.findUnique.mockResolvedValue(buatUser());
      prisma.otpCode.findFirst.mockResolvedValue({
        createdAt: new Date(Date.now() - 10 * 60 * 1000),
      });
      prisma.otpCode.count.mockResolvedValue(5);

      const hasil = await service.lupaPassword({ email: 'budi@contoh.com' });

      expect(hasil).toEqual({ message: PESAN_LUPA });
      expect(prisma.otpCode.create).not.toHaveBeenCalled();
      expect(mail.kirimKodeReset).not.toHaveBeenCalled();
    });

    it('tetap membalas netral dan menghapus kode bila email gagal dikirim', async () => {
      prisma.user.findUnique.mockResolvedValue(buatUser());
      prisma.otpCode.findFirst.mockResolvedValue(null);
      prisma.otpCode.count.mockResolvedValue(0);
      prisma.otpCode.create.mockResolvedValue({ id: 'otp-gagal' });
      prisma.otpCode.delete.mockResolvedValue({});
      mail.kirimKodeReset.mockRejectedValue(new Error('resend down'));

      const hasil = await service.lupaPassword({ email: 'budi@contoh.com' });

      expect(hasil).toEqual({ message: PESAN_LUPA });
      expect(prisma.otpCode.delete).toHaveBeenCalledWith({
        where: { id: 'otp-gagal' },
      });
    });
  });

  describe('resetPassword', () => {
    it('berhasil mereset sandi, menandai kode terpakai, dan kode tidak bisa dipakai ulang', async () => {
      const user = buatUser({ emailVerified: false });
      const daftar = [buatOtp({ usedAt: null })];
      prisma.user.findUnique.mockResolvedValue(user);
      prisma.user.update.mockImplementation(
        async (args: { data: Partial<User> }) => ({ ...user, ...args.data }),
      );
      pasangOtpPrisma(prisma, daftar);

      const hasil = await service.resetPassword({
        email: 'budi@contoh.com',
        kode: '123456',
        passwordBaru: 'sandiBaru123',
      });

      expect(hasil.message).toContain('berhasil direset');
      expect(prisma.user.update).toHaveBeenCalledTimes(1);
      const dataUser = prisma.user.update.mock.calls[0][0].data as {
        passwordHash: string;
        emailVerified: boolean;
        passwordChangedAt: Date;
      };
      expect(dataUser.emailVerified).toBe(true);
      expect(dataUser.passwordChangedAt).toBeInstanceOf(Date);
      expect(dataUser.passwordHash).not.toBe('sandiBaru123');
      expect(await bcrypt.compare('sandiBaru123', dataUser.passwordHash)).toBe(
        true,
      );
      expect(daftar[0].usedAt).not.toBeNull();

      await expect(
        service.resetPassword({
          email: 'budi@contoh.com',
          kode: '123456',
          passwordBaru: 'sandiLain123',
        }),
      ).rejects.toBeInstanceOf(BadRequestException);
      expect(prisma.user.update).toHaveBeenCalledTimes(1);
    });

    it('kode salah menambah percobaan dan kode hangus setelah 5 kali salah', async () => {
      const user = buatUser();
      const daftar = [buatOtp({ id: 'otp-hangus', percobaan: 0 })];
      prisma.user.findUnique.mockResolvedValue(user);
      pasangOtpPrisma(prisma, daftar);

      for (let i = 1; i <= 4; i++) {
        await expect(
          service.resetPassword({
            email: user.email!,
            kode: '000000',
            passwordBaru: 'sandiBaru123',
          }),
        ).rejects.toThrow(new BadRequestException(PESAN_RESET_GAGAL));
        expect(daftar[0].percobaan).toBe(i);
        expect(daftar[0].usedAt).toBeNull();
      }

      await expect(
        service.resetPassword({
          email: user.email!,
          kode: '000000',
          passwordBaru: 'sandiBaru123',
        }),
      ).rejects.toThrow(new BadRequestException(PESAN_RESET_GAGAL));
      expect(daftar[0].percobaan).toBe(5);
      expect(daftar[0].usedAt).not.toBeNull();

      // Setelah hangus, kode benar pun ditolak.
      await expect(
        service.resetPassword({
          email: user.email!,
          kode: '123456',
          passwordBaru: 'sandiBaru123',
        }),
      ).rejects.toBeInstanceOf(BadRequestException);
      expect(prisma.user.update).not.toHaveBeenCalled();
    });

    it('menolak kode kedaluwarsa dengan pesan generik', async () => {
      const user = buatUser();
      const daftar = [
        buatOtp({
          expiresAt: new Date(Date.now() - 60_000),
        }),
      ];
      prisma.user.findUnique.mockResolvedValue(user);
      pasangOtpPrisma(prisma, daftar);

      await expect(
        service.resetPassword({
          email: user.email!,
          kode: '123456',
          passwordBaru: 'sandiBaru123',
        }),
      ).rejects.toThrow(new BadRequestException(PESAN_RESET_GAGAL));
      expect(prisma.user.update).not.toHaveBeenCalled();
    });

    it('kode VERIFIKASI tidak bisa dipakai untuk reset kata sandi', async () => {
      const user = buatUser();
      const daftar = [
        buatOtp({
          tujuan: OtpTujuan.VERIFIKASI,
          codeHash: bcrypt.hashSync('123456', 4),
        }),
      ];
      prisma.user.findUnique.mockResolvedValue(user);
      pasangOtpPrisma(prisma, daftar);

      await expect(
        service.resetPassword({
          email: user.email!,
          kode: '123456',
          passwordBaru: 'sandiBaru123',
        }),
      ).rejects.toBeInstanceOf(BadRequestException);
      expect(prisma.user.update).not.toHaveBeenCalled();
      expect(daftar[0].usedAt).toBeNull();
    });

    it('kode RESET tidak bisa dipakai untuk verifikasi email', async () => {
      const user = buatUser({ emailVerified: false });
      const daftar = [buatOtp({ tujuan: OtpTujuan.RESET })];
      prisma.user.findUnique.mockResolvedValue(user);
      pasangOtpPrisma(prisma, daftar);

      await expect(
        service.verifikasiOtp({ email: user.email!, kode: '123456' }),
      ).rejects.toBeInstanceOf(BadRequestException);
      expect(user.emailVerified).toBe(false);
    });

    it('boleh dipakai akun Google (passwordHash null) untuk menambah kata sandi', async () => {
      const user = buatUser({ passwordHash: null });
      const daftar = [buatOtp()];
      prisma.user.findUnique.mockResolvedValue(user);
      prisma.user.update.mockImplementation(
        async (args: { data: Partial<User> }) => ({ ...user, ...args.data }),
      );
      pasangOtpPrisma(prisma, daftar);

      await service.resetPassword({
        email: user.email!,
        kode: '123456',
        passwordBaru: 'sandiGoogle123',
      });

      const data = prisma.user.update.mock.calls[0][0].data as {
        passwordHash: string;
      };
      expect(await bcrypt.compare('sandiGoogle123', data.passwordHash)).toBe(
        true,
      );
    });
  });

  describe('pendaftaran dan login guru', () => {
    it('register guru tidak memberi token dan mewajibkan verifikasi email', async () => {
      const guru = buatUser({
        role: Role.GURU,
        email: 'guru@contoh.com',
        emailVerified: false,
        sekolah: 'SD Negeri 1',
      });
      prisma.user.create.mockResolvedValue(guru);

      const hasil = await service.registerGuru({
        nama: 'Bu Guru',
        email: 'Guru@Contoh.com',
        sekolah: 'SD Negeri 1',
        password: 'sandiGuru123',
      });

      expect(prisma.user.create).toHaveBeenCalledWith({
        data: {
          nama: 'Bu Guru',
          email: 'guru@contoh.com',
          sekolah: 'SD Negeri 1',
          passwordHash: expect.any(String),
          emailVerified: false,
          role: Role.GURU,
        },
      });
      expect(hasil).toEqual({
        email: 'guru@contoh.com',
        butuhVerifikasi: true,
        pesan: 'Kode verifikasi sudah dikirim ke email kamu.',
      });
      expect(hasil).not.toHaveProperty('accessToken');
      expect(mail.kirimOtp).toHaveBeenCalledTimes(1);
      expect(jwt.signAsync).not.toHaveBeenCalled();
    });

    it('login guru sebelum verifikasi ditolak 403, setelah verify-otp berhasil', async () => {
      const guru = buatUser({
        role: Role.GURU,
        email: 'guru@contoh.com',
        emailVerified: false,
        passwordHash: bcrypt.hashSync('sandiGuru123', 4),
      });
      prisma.user.findUnique.mockResolvedValue(guru);

      await expect(
        service.loginGuru(
          {
            email: 'guru@contoh.com',
            password: 'sandiGuru123',
          },
          'ip-uji',
        ),
      ).rejects.toMatchObject({
        response: {
          kode: 'EMAIL_BELUM_VERIFIKASI',
          statusCode: 403,
        },
      });

      const daftar = [
        buatOtp({
          tujuan: OtpTujuan.VERIFIKASI,
          codeHash: bcrypt.hashSync('123456', 4),
        }),
      ];
      pasangOtpPrisma(prisma, daftar);
      prisma.user.update.mockResolvedValue({ ...guru, emailVerified: true });

      const hasil = await service.verifikasiOtp({
        email: 'guru@contoh.com',
        kode: '123456',
      });
      expect(hasil.accessToken).toBe('token-uji');
      expect(hasil.user.role).toBe(Role.GURU);

      prisma.user.findUnique.mockResolvedValue({
        ...guru,
        emailVerified: true,
      });
      const login = await service.loginGuru(
        {
          email: 'guru@contoh.com',
          password: 'sandiGuru123',
        },
        'ip-uji',
      );
      expect(login.accessToken).toBe('token-uji');
    });
  });

  describe('kode error 403 email belum terverifikasi', () => {
    it.each([
      ['siswa', Role.SISWA],
      ['admin', Role.ADMIN],
    ] as const)(
      'login %s belum verifikasi membawa kode EMAIL_BELUM_VERIFIKASI',
      async (_nama, role) => {
        const user = buatUser({
          role,
          emailVerified: false,
          passwordHash: bcrypt.hashSync('sandiBenar123', 4),
        });
        prisma.user.findUnique.mockResolvedValue(user);

        const jalankan =
          role === Role.ADMIN
            ? service.loginAdmin(
                { email: user.email!, password: 'sandiBenar123' },
                'ip-uji',
              )
            : service.loginSiswa(
                { email: user.email!, password: 'sandiBenar123' },
                'ip-uji',
              );

        await expect(jalankan).rejects.toMatchObject({
          status: 403,
          response: {
            statusCode: 403,
            message:
              'Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu.',
            kode: 'EMAIL_BELUM_VERIFIKASI',
          },
        });
        expect(jwt.signAsync).not.toHaveBeenCalled();
      },
    );
  });

  describe('login dengan passwordHash kosong', () => {
    it('login siswa memberi pesan akun Google, bukan crash', async () => {
      prisma.user.findUnique.mockResolvedValue(
        buatUser({ passwordHash: null }),
      );

      await expect(
        service.loginSiswa(
          { email: 'budi@contoh.com', password: 'apaSaja1' },
          'ip-uji',
        ),
      ).rejects.toThrow(new UnauthorizedException(PESAN_AKUN_GOOGLE));
    });

    it('login guru memberi pesan akun Google, bukan crash', async () => {
      prisma.user.findUnique.mockResolvedValue(
        buatUser({ role: Role.GURU, passwordHash: null }),
      );

      await expect(
        service.loginGuru(
          { email: 'budi@contoh.com', password: 'apaSaja1' },
          'ip-uji',
        ),
      ).rejects.toThrow(new UnauthorizedException(PESAN_AKUN_GOOGLE));
    });
  });

  describe('kunci percobaan login per email + IP', () => {
    function penggunaDuaEmail() {
      const sandi = bcrypt.hashSync('sandiBenar123', 4);
      prisma.user.findUnique.mockImplementation(
        async (args: { where: { email: string } }) => {
          if (args.where.email === 'budi@contoh.com') {
            return buatUser({ passwordHash: sandi });
          }
          if (args.where.email === 'sari@contoh.com') {
            return buatUser({
              id: 'user-2',
              email: 'sari@contoh.com',
              passwordHash: sandi,
            });
          }
          if (args.where.email === 'admin@contoh.com') {
            return buatUser({
              id: 'admin-1',
              email: 'admin@contoh.com',
              role: Role.ADMIN,
              passwordHash: sandi,
            });
          }
          return null;
        },
      );
      return sandi;
    }

    it('5 kegagalan dari IP A mengunci A, tetapi IP B tetap bisa login dan email lain aman', async () => {
      penggunaDuaEmail();

      for (let i = 0; i < 5; i++) {
        await expect(
          service.loginSiswa(
            { email: 'budi@contoh.com', password: 'sandiSalah123' },
            'ip-a',
          ),
        ).rejects.toBeInstanceOf(UnauthorizedException);
      }

      await expect(
        service.loginSiswa(
          { email: 'budi@contoh.com', password: 'sandiBenar123' },
          'ip-a',
        ),
      ).rejects.toMatchObject({ status: 429 });

      // Penyerang dari IP A tidak bisa mengunci pemilik sah dari IP B.
      const hasil = await service.loginSiswa(
        { email: 'budi@contoh.com', password: 'sandiBenar123' },
        'ip-b',
      );
      expect(hasil.accessToken).toBe('token-uji');

      const emailLain = await service.loginSiswa(
        { email: 'sari@contoh.com', password: 'sandiBenar123' },
        'ip-a',
      );
      expect(emailLain.accessToken).toBe('token-uji');
    });

    it('login admin juga dikunci per email + IP, bukan per email saja', async () => {
      penggunaDuaEmail();

      for (let i = 0; i < 5; i++) {
        await expect(
          service.loginAdmin(
            { email: 'admin@contoh.com', password: 'sandiSalah123' },
            'ip-a',
          ),
        ).rejects.toBeInstanceOf(UnauthorizedException);
      }

      await expect(
        service.loginAdmin(
          { email: 'admin@contoh.com', password: 'sandiBenar123' },
          'ip-a',
        ),
      ).rejects.toMatchObject({ status: 429 });

      const adminSah = await service.loginAdmin(
        { email: 'admin@contoh.com', password: 'sandiBenar123' },
        'ip-b',
      );
      expect(adminSah.accessToken).toBe('token-uji');
      expect(adminSah.user.role).toBe(Role.ADMIN);
    });

    it('30 kegagalan dari banyak IP memicu pengaman global untuk email itu', async () => {
      penggunaDuaEmail();

      for (let i = 0; i < 30; i++) {
        await expect(
          service.loginSiswa(
            { email: 'budi@contoh.com', password: 'sandiSalah123' },
            `ip-${i}`,
          ),
        ).rejects.toBeInstanceOf(UnauthorizedException);
      }

      // IP baru yang belum pernah gagal pun ikut ditolak sementara.
      await expect(
        service.loginSiswa(
          { email: 'budi@contoh.com', password: 'sandiBenar123' },
          'ip-baru',
        ),
      ).rejects.toMatchObject({ status: 429 });

      // Email lain dari IP yang sama tetap bisa login.
      const emailLain = await service.loginSiswa(
        { email: 'sari@contoh.com', password: 'sandiBenar123' },
        'ip-baru',
      );
      expect(emailLain.accessToken).toBe('token-uji');
    });
  });

  describe('verifikasiOtp', () => {
    it('5 kode salah menghanguskan kode sehingga kode benar ditolak', async () => {
      const user = buatUser({ emailVerified: false });
      const daftar = [
        buatOtp({
          tujuan: OtpTujuan.VERIFIKASI,
          codeHash: bcrypt.hashSync('123456', 4),
        }),
      ];
      prisma.user.findUnique.mockResolvedValue(user);
      pasangOtpPrisma(prisma, daftar);

      for (let i = 1; i <= 5; i++) {
        await expect(
          service.verifikasiOtp({ email: user.email!, kode: '000000' }),
        ).rejects.toBeInstanceOf(BadRequestException);
        expect(daftar[0].percobaan).toBe(i);
      }
      expect(daftar[0].usedAt).not.toBeNull();

      await expect(
        service.verifikasiOtp({ email: user.email!, kode: '123456' }),
      ).rejects.toBeInstanceOf(BadRequestException);
      expect(user.emailVerified).toBe(false);
    });
  });

  describe('masukDenganGoogle', () => {
    let verifySpy: jest.SpyInstance;

    beforeEach(() => {
      process.env.GOOGLE_CLIENT_ID = 'client-web-uji';
      verifySpy = jest.spyOn(OAuth2Client.prototype, 'verifyIdToken');
    });

    function tokenPayload(override: Record<string, unknown> = {}) {
      return {
        email: 'siswa@gmail.com',
        email_verified: true,
        name: 'Siswa Google',
        ...override,
      };
    }

    it('token valid: user lama ditautkan tanpa membuat duplikat dan profilLengkap dihitung', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () => tokenPayload(),
      } as never);
      const user = buatUser({
        id: 'user-lama',
        email: 'siswa@gmail.com',
        role: Role.GURU,
        sekolah: 'SMP 1',
        kelas: '7A',
        nisn: '1234567890',
      });
      prisma.user.findFirst.mockResolvedValue(user);

      const hasil = await service.masukDenganGoogle({ idToken: 'id-token' });

      expect(verifySpy).toHaveBeenCalledWith({
        idToken: 'id-token',
        audience: 'client-web-uji',
      });
      expect(prisma.user.create).not.toHaveBeenCalled();
      expect(prisma.user.findFirst).toHaveBeenCalledWith({
        where: { email: { equals: 'siswa@gmail.com', mode: 'insensitive' } },
      });
      expect(hasil.accessToken).toBe('token-uji');
      expect(hasil.user.id).toBe('user-lama');
      expect(hasil.profilLengkap).toBe(true);
      expect(jwt.signAsync).toHaveBeenCalledWith({
        sub: 'user-lama',
        role: Role.GURU,
        nama: user.nama,
      });
    });

    it('user lama belum terverifikasi: password lama dihapus, OTP dihanguskan, lalu password lama ditolak', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () => tokenPayload(),
      } as never);
      const user = buatUser({
        email: 'siswa@gmail.com',
        emailVerified: false,
        passwordHash: bcrypt.hashSync('sandiPenyerang123', 4),
        sekolah: null,
        kelas: null,
        nisn: null,
      });
      prisma.user.findFirst.mockResolvedValue(user);
      prisma.user.update.mockImplementation(
        async (args: { data: Partial<User> }) => {
          Object.assign(user, args.data);
          return user;
        },
      );
      prisma.otpCode.updateMany.mockResolvedValue({ count: 2 });

      const hasil = await service.masukDenganGoogle({ idToken: 'id-token' });

      expect(prisma.user.update).toHaveBeenCalledWith({
        where: { id: user.id },
        data: { emailVerified: true, passwordHash: null },
      });
      expect(prisma.otpCode.updateMany).toHaveBeenCalledWith({
        where: { userId: user.id, usedAt: null },
        data: { usedAt: expect.any(Date) },
      });
      expect(hasil.user.emailVerified).toBe(true);
      expect(hasil.profilLengkap).toBe(false);
      expect(prisma.user.create).not.toHaveBeenCalled();

      // Kata sandi yang dibuat sebelum verifikasi tidak boleh berlaku lagi.
      prisma.user.findUnique.mockResolvedValue({ ...user });
      await expect(
        service.loginSiswa(
          {
            email: 'siswa@gmail.com',
            password: 'sandiPenyerang123',
          },
          'ip-uji',
        ),
      ).rejects.toThrow(new UnauthorizedException(PESAN_AKUN_GOOGLE));
    });

    it('user lama sudah terverifikasi: password tetap dipertahankan dan masih bisa login', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () => tokenPayload(),
      } as never);
      const user = buatUser({
        email: 'siswa@gmail.com',
        emailVerified: true,
        passwordHash: bcrypt.hashSync('sandiSah123', 4),
      });
      prisma.user.findFirst.mockResolvedValue(user);

      await service.masukDenganGoogle({ idToken: 'id-token' });

      expect(prisma.user.update).not.toHaveBeenCalled();
      expect(prisma.otpCode.updateMany).not.toHaveBeenCalled();

      prisma.user.findUnique.mockResolvedValue(user);
      const hasil = await service.loginSiswa(
        {
          email: 'siswa@gmail.com',
          password: 'sandiSah123',
        },
        'ip-uji',
      );
      expect(hasil.accessToken).toBe('token-uji');
    });

    it('user baru dibuat role SISWA dengan passwordHash null dan email terverifikasi', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () =>
          tokenPayload({ email: 'Siswa.Baru@Gmail.com', name: '  Baru  ' }),
      } as never);
      prisma.user.findFirst.mockResolvedValue(null);
      const userBaru = buatUser({
        id: 'user-baru',
        nama: 'Baru',
        email: 'siswa.baru@gmail.com',
        role: Role.SISWA,
        passwordHash: null,
        emailVerified: true,
      });
      prisma.user.create.mockResolvedValue(userBaru);

      const hasil = await service.masukDenganGoogle({ idToken: 'id-token' });

      expect(prisma.user.create).toHaveBeenCalledWith({
        data: {
          nama: 'Baru',
          email: 'siswa.baru@gmail.com',
          passwordHash: null,
          emailVerified: true,
          role: Role.SISWA,
        },
      });
      expect(hasil.accessToken).toBe('token-uji');
      expect(hasil.profilLengkap).toBe(false);
    });

    it('peran GURU membuat akun guru baru dengan profil belum lengkap', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () =>
          tokenPayload({ email: 'guru@gmail.com', name: 'Bu Guru' }),
      } as never);
      prisma.user.findFirst.mockResolvedValue(null);
      const guruBaru = buatUser({
        id: 'guru-baru',
        nama: 'Bu Guru',
        email: 'guru@gmail.com',
        role: Role.GURU,
        sekolah: null,
        kelas: null,
        nisn: null,
        passwordHash: null,
        emailVerified: true,
      });
      prisma.user.create.mockResolvedValue(guruBaru);

      const hasil = await service.masukDenganGoogle({
        idToken: 'id-token',
        peran: 'GURU',
      });

      expect(prisma.user.create).toHaveBeenCalledWith({
        data: {
          nama: 'Bu Guru',
          email: 'guru@gmail.com',
          passwordHash: null,
          emailVerified: true,
          role: Role.GURU,
        },
      });
      expect(hasil.user.role).toBe(Role.GURU);
      expect(hasil.profilLengkap).toBe(false);

      // Setelah nama + sekolah diisi lewat PATCH profil, profil dianggap lengkap.
      prisma.user.findUnique.mockResolvedValue({
        ...guruBaru,
        sekolah: 'SD Negeri 1',
      });
      prisma.user.update.mockResolvedValue({
        ...guruBaru,
        sekolah: 'SD Negeri 1',
      });
      await service.perbaruiProfil(guruBaru.id, {
        nama: 'Bu Guru',
        sekolah: 'SD Negeri 1',
      });
      prisma.user.findFirst.mockResolvedValue({
        ...guruBaru,
        sekolah: 'SD Negeri 1',
      });
      const ulang = await service.masukDenganGoogle({
        idToken: 'id-token',
        peran: 'GURU',
      });
      expect(ulang.profilLengkap).toBe(true);
    });

    it('menolak akun siswa yang mencoba masuk lewat pintu guru', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () => tokenPayload(),
      } as never);
      prisma.user.findFirst.mockResolvedValue(
        buatUser({ email: 'siswa@gmail.com', role: Role.SISWA }),
      );

      await expect(
        service.masukDenganGoogle({ idToken: 'id-token', peran: 'GURU' }),
      ).rejects.toMatchObject({
        status: 403,
        response: {
          statusCode: 403,
          message:
            'Akun ini terdaftar sebagai siswa. Masuk lewat halaman siswa.',
          kode: 'PERAN_TIDAK_COCOK',
        },
      });
      expect(jwt.signAsync).not.toHaveBeenCalled();
    });

    it('menolak akun guru yang mencoba masuk lewat pintu siswa', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () => tokenPayload(),
      } as never);
      prisma.user.findFirst.mockResolvedValue(
        buatUser({ email: 'siswa@gmail.com', role: Role.GURU }),
      );

      await expect(
        service.masukDenganGoogle({ idToken: 'id-token', peran: 'SISWA' }),
      ).rejects.toMatchObject({
        status: 403,
        response: {
          statusCode: 403,
          message:
            'Akun ini terdaftar sebagai guru. Masuk lewat halaman guru.',
          kode: 'PERAN_TIDAK_COCOK',
        },
      });
      expect(jwt.signAsync).not.toHaveBeenCalled();
    });

    it('menolak email Google yang belum terverifikasi', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () => tokenPayload({ email_verified: false }),
      } as never);

      await expect(
        service.masukDenganGoogle({ idToken: 'id-token' }),
      ).rejects.toBeInstanceOf(UnauthorizedException);
      expect(prisma.user.findFirst).not.toHaveBeenCalled();
      expect(prisma.user.create).not.toHaveBeenCalled();
    });

    it('menolak akun admin yang masuk lewat Google', async () => {
      verifySpy.mockResolvedValue({
        getPayload: () => tokenPayload({ email: 'admin@jafun.test' }),
      } as never);
      prisma.user.findFirst.mockResolvedValue(
        buatUser({ email: 'admin@jafun.test', role: Role.ADMIN }),
      );

      await expect(
        service.masukDenganGoogle({ idToken: 'id-token' }),
      ).rejects.toBeInstanceOf(ForbiddenException);
      expect(prisma.user.update).not.toHaveBeenCalled();
      expect(prisma.user.create).not.toHaveBeenCalled();
      expect(jwt.signAsync).not.toHaveBeenCalled();
    });

    it('menolak bila GOOGLE_CLIENT_ID belum diset', async () => {
      delete process.env.GOOGLE_CLIENT_ID;

      await expect(
        service.masukDenganGoogle({ idToken: 'id-token' }),
      ).rejects.toBeInstanceOf(UnauthorizedException);
      expect(verifySpy).not.toHaveBeenCalled();
      expect(prisma.user.findFirst).not.toHaveBeenCalled();
    });

    it('menolak token yang gagal diverifikasi', async () => {
      verifySpy.mockRejectedValue(new Error('invalid token'));

      await expect(
        service.masukDenganGoogle({ idToken: 'token-palsu' }),
      ).rejects.toBeInstanceOf(UnauthorizedException);
      expect(prisma.user.findFirst).not.toHaveBeenCalled();
    });
  });

  describe('perbaruiProfil', () => {
    it('memperbarui data profil siswa sendiri', async () => {
      const user = buatUser();
      prisma.user.findUnique.mockResolvedValue(user);
      prisma.user.update.mockImplementation(
        async (args: { data: Partial<User> }) => ({ ...user, ...args.data }),
      );

      const hasil = await service.perbaruiProfil(user.id, {
        nama: 'Nama Baru',
        sekolah: 'SMP 2',
        kelas: '8B',
        nisn: '9876543210',
      });

      expect(prisma.user.update).toHaveBeenCalledWith({
        where: { id: user.id },
        data: {
          nama: 'Nama Baru',
          sekolah: 'SMP 2',
          kelas: '8B',
          nisn: '9876543210',
        },
      });
      expect(hasil.pesan).toContain('berhasil');
      expect(hasil.user.nisn).toBe('9876543210');
      expect(hasil.user.sekolah).toBe('SMP 2');
    });

    it('mengembalikan 409 saat NISN sudah dipakai akun lain', async () => {
      const user = buatUser();
      prisma.user.findUnique.mockResolvedValue(user);
      prisma.user.update.mockRejectedValue(
        new Prisma.PrismaClientKnownRequestError('duplikat', {
          code: 'P2002',
          clientVersion: 'uji',
          meta: { target: ['nisn'] },
        }),
      );

      await expect(
        service.perbaruiProfil(user.id, { nisn: '1111222233' }),
      ).rejects.toBeInstanceOf(ConflictException);
    });

    it('guru hanya boleh memperbarui nama dan sekolah', async () => {
      const guru = buatUser({ role: Role.GURU, emailVerified: true });
      prisma.user.findUnique.mockResolvedValue(guru);
      prisma.user.update.mockImplementation(
        async (args: { data: Partial<User> }) => ({ ...guru, ...args.data }),
      );

      const hasil = await service.perbaruiProfil(guru.id, {
        nama: 'Bu Guru',
        sekolah: 'SD Negeri 1',
      });
      expect(prisma.user.update).toHaveBeenCalledWith({
        where: { id: guru.id },
        data: { nama: 'Bu Guru', sekolah: 'SD Negeri 1' },
      });
      expect(hasil.user.sekolah).toBe('SD Negeri 1');

      await expect(
        service.perbaruiProfil(guru.id, { nisn: '1111222233' }),
      ).rejects.toBeInstanceOf(BadRequestException);
      await expect(
        service.perbaruiProfil(guru.id, { kelas: '6A' }),
      ).rejects.toBeInstanceOf(BadRequestException);
    });

    it('menolak akun admin dan body kosong', async () => {
      prisma.user.findUnique.mockResolvedValue(
        buatUser({ role: Role.ADMIN }),
      );
      await expect(
        service.perbaruiProfil('user-1', { nama: 'Admin' }),
      ).rejects.toBeInstanceOf(ForbiddenException);

      await expect(service.perbaruiProfil('user-1', {})).rejects.toBeInstanceOf(
        BadRequestException,
      );
    });
  });
});
