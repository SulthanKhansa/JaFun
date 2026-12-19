import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { OtpTujuan, Prisma, Role, User } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { randomInt } from 'crypto';
import { OAuth2Client } from 'google-auth-library';
import { MailService } from '../mail/mail.service';
import { PrismaService } from '../prisma/prisma.service';
import { GoogleLoginDto } from './dto/google-login.dto';
import { KirimUlangOtpDto } from './dto/kirim-ulang-otp.dto';
import { LoginAdminDto } from './dto/login-admin.dto';
import { LoginGuruDto } from './dto/login-guru.dto';
import { LoginSiswaDto } from './dto/login-siswa.dto';
import { LupaPasswordDto } from './dto/lupa-password.dto';
import { RegisterGuruDto } from './dto/register-guru.dto';
import { RegisterSiswaDto } from './dto/register-siswa.dto';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { UpdateProfilDto } from './dto/update-profil.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';

const SALT_ROUNDS = 10;
const OTP_BERLAKU_MS = 5 * 60 * 1000;
const OTP_RESET_BERLAKU_MS = 10 * 60 * 1000;
const OTP_JEDA_KIRIM_MS = 60 * 1000;
const RESET_JEDA_KIRIM_MS = 60 * 1000;
const RESET_MAKS_PER_JAM = 5;
const OTP_MAKS_PERCOBAAN = 5;

// Batas percobaan kata sandi per akun+IP. Disimpan di memori: cukup untuk satu
// instance Render dan tidak menambah query database pada tiap login.
const LOGIN_MAKS_GAGAL = 5;
const LOGIN_JENDELA_GAGAL_MS = 5 * 60 * 1000;
const LOGIN_KUNCI_MS = 5 * 60 * 1000;

// Pengaman brute force terdistribusi: total gagal per email dari banyak IP.
// Ambang jauh lebih tinggi agar penyerang dari IP lain tidak mudah mengunci
// akun sah (kunci per email+IP tetap 5 percobaan).
const LOGIN_GLOBAL_MAKS_GAGAL = 30;
const LOGIN_GLOBAL_JENDELA_GAGAL_MS = 60 * 60 * 1000;
const LOGIN_GLOBAL_KUNCI_MS = 15 * 60 * 1000;

export const KODE_EMAIL_BELUM_VERIFIKASI = 'EMAIL_BELUM_VERIFIKASI';
export const KODE_PERAN_TIDAK_COCOK = 'PERAN_TIDAK_COCOK';

const PESAN_LUPA_PASSWORD =
  'Jika email terdaftar, kode reset sudah dikirim ke email kamu.';
const PESAN_RESET_GAGAL = 'Kode reset tidak valid atau sudah kedaluwarsa.';
const PESAN_AKUN_GOOGLE =
  'Akun ini masuk lewat Google. Gunakan tombol Masuk dengan Google atau atur kata sandi lewat Lupa kata sandi.';
const PESAN_LOGIN_TERKUNCI =
  'Terlalu banyak percobaan masuk. Coba lagi dalam 5 menit.';
const PESAN_BELUM_VERIFIKASI =
  'Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu.';

interface PercobaanLogin {
  gagal: number;
  kunciSampai: number;
  kedaluwarsa: number;
}

function kunciLoginPerIp(email: string, ip: string): string {
  return `${email}\n${ip.trim() || 'tidak-diketahui'}`;
}

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);
  private readonly percobaanLogin = new Map<string, PercobaanLogin>();
  private readonly percobaanLoginGlobal = new Map<string, PercobaanLogin>();

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly mail: MailService,
  ) {}

  /**
   * Mendaftarkan siswa dan mengirim kode OTP ke emailnya.
   * Token belum diterbitkan sampai email diverifikasi.
   */
  async registerSiswa(dto: RegisterSiswaDto) {
    const passwordHash = await bcrypt.hash(dto.password, SALT_ROUNDS);

    try {
      const user = await this.prisma.user.create({
        data: {
          nama: dto.nama.trim(),
          email: dto.email.trim().toLowerCase(),
          nisn: dto.nisn.trim(),
          kelas: dto.kelas.trim(),
          passwordHash,
          role: Role.SISWA,
        },
      });

      await this.kirimKodeOtp(user);

      return {
        email: user.email,
        butuhVerifikasi: true,
        pesan: 'Kode verifikasi sudah dikirim ke email kamu.',
      };
    } catch (error) {
      this.handleUniqueError(error);
    }
  }

  async registerGuru(dto: RegisterGuruDto) {
    const passwordHash = await bcrypt.hash(dto.password, SALT_ROUNDS);

    try {
      const user = await this.prisma.user.create({
        data: {
          nama: dto.nama.trim(),
          email: dto.email.trim().toLowerCase(),
          sekolah: dto.sekolah.trim(),
          passwordHash,
          // Guru wajib membuktikan kepemilikan email sebelum mendapat token.
          emailVerified: false,
          role: Role.GURU,
        },
      });

      await this.kirimKodeOtp(user);

      return {
        email: user.email,
        butuhVerifikasi: true,
        pesan: 'Kode verifikasi sudah dikirim ke email kamu.',
      };
    } catch (error) {
      this.handleUniqueError(error);
    }
  }

  async loginSiswa(dto: LoginSiswaDto, ip: string) {
    const email = dto.email.trim().toLowerCase();
    this.pastikanTidakTerkunci(email, ip);

    const user = await this.prisma.user.findUnique({ where: { email } });

    if (!user || user.role !== Role.SISWA) {
      this.catatGagalLogin(email, ip);
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    if (!user.passwordHash) {
      throw new UnauthorizedException(PESAN_AKUN_GOOGLE);
    }

    const valid = await bcrypt.compare(dto.password, user.passwordHash);
    if (!valid) {
      this.catatGagalLogin(email, ip);
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    if (!user.emailVerified) {
      throw this.emailBelumVerifikasi();
    }

    this.catatSuksesLogin(email, ip);
    return this.buildAuthResponse(user);
  }

  async loginGuru(dto: LoginGuruDto, ip: string) {
    const email = dto.email.trim().toLowerCase();
    this.pastikanTidakTerkunci(email, ip);

    const user = await this.prisma.user.findUnique({ where: { email } });

    if (!user || user.role !== Role.GURU) {
      this.catatGagalLogin(email, ip);
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    if (!user.passwordHash) {
      throw new UnauthorizedException(PESAN_AKUN_GOOGLE);
    }

    return this.verifyAndBuild(
      user,
      dto.password,
      'Email atau kata sandi salah',
      email,
      ip,
    );
  }

  async loginAdmin(dto: LoginAdminDto, ip: string) {
    const email = dto.email.trim().toLowerCase();
    this.pastikanTidakTerkunci(email, ip);

    const user = await this.prisma.user.findUnique({ where: { email } });

    if (!user || user.role !== Role.ADMIN) {
      this.catatGagalLogin(email, ip);
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    if (!user.passwordHash) {
      throw new UnauthorizedException(PESAN_AKUN_GOOGLE);
    }

    return this.verifyAndBuild(
      user,
      dto.password,
      'Email atau kata sandi salah',
      email,
      ip,
    );
  }

  /**
   * Meminta kode reset kata sandi.
   * Selalu mengembalikan pesan netral yang sama (anti-enumerasi email),
   * termasuk saat email tidak terdaftar, admin, atau terkena cooldown.
   */
  async lupaPassword(dto: LupaPasswordDto) {
    const email = dto.email.trim().toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email } });

    if (!user || (user.role !== Role.SISWA && user.role !== Role.GURU)) {
      // Samakan biaya komputasi dengan jalur email terdaftar.
      await bcrypt.hash('000000', SALT_ROUNDS);
      return { message: PESAN_LUPA_PASSWORD };
    }

    const sekarang = Date.now();
    const [terakhir, jumlahSejamTerakhir] = await Promise.all([
      this.prisma.otpCode.findFirst({
        where: { userId: user.id, tujuan: OtpTujuan.RESET },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.otpCode.count({
        where: {
          userId: user.id,
          tujuan: OtpTujuan.RESET,
          createdAt: { gte: new Date(sekarang - 60 * 60 * 1000) },
        },
      }),
    ]);

    if (
      (terakhir &&
        sekarang - terakhir.createdAt.getTime() < RESET_JEDA_KIRIM_MS) ||
      jumlahSejamTerakhir >= RESET_MAKS_PER_JAM
    ) {
      return { message: PESAN_LUPA_PASSWORD };
    }

    const kode = randomInt(0, 1_000_000).toString().padStart(6, '0');
    const codeHash = await bcrypt.hash(kode, SALT_ROUNDS);
    const dibuat = await this.prisma.otpCode.create({
      data: {
        userId: user.id,
        codeHash,
        tujuan: OtpTujuan.RESET,
        expiresAt: new Date(sekarang + OTP_RESET_BERLAKU_MS),
      },
    });

    try {
      await this.mail.kirimKodeReset(user.email ?? email, user.nama, kode);
    } catch {
      // Email gagal dikirim: hapus kode agar kuota tidak terpakai dan tetap
      // balas 200 netral. Jangan pernah mencatat kode ke log.
      await this.prisma.otpCode
        .delete({ where: { id: dibuat.id } })
        .catch(() => undefined);
      this.logger.error('Gagal mengirim email reset kata sandi.');
    }

    return { message: PESAN_LUPA_PASSWORD };
  }

  /**
   * Menyelesaikan reset kata sandi dengan kode 6 digit.
   * Hanya kode bertujuan RESET yang dipakai; kode verifikasi tidak berlaku.
   */
  async resetPassword(dto: ResetPasswordDto) {
    const email = dto.email.trim().toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email } });

    if (!user || user.role === Role.ADMIN) {
      throw new BadRequestException(PESAN_RESET_GAGAL);
    }

    const otp = await this.prisma.otpCode.findFirst({
      where: {
        userId: user.id,
        tujuan: OtpTujuan.RESET,
        usedAt: null,
        expiresAt: { gt: new Date() },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!otp) {
      throw new BadRequestException(PESAN_RESET_GAGAL);
    }

    const cocok = await bcrypt.compare(dto.kode, otp.codeHash);
    if (!cocok) {
      const percobaanBaru = otp.percobaan + 1;
      await this.prisma.otpCode.update({
        where: { id: otp.id },
        data: {
          percobaan: percobaanBaru,
          ...(percobaanBaru >= OTP_MAKS_PERCOBAAN
            ? { usedAt: new Date() }
            : {}),
        },
      });
      throw new BadRequestException(PESAN_RESET_GAGAL);
    }

    const passwordHash = await bcrypt.hash(dto.passwordBaru, SALT_ROUNDS);
    await this.prisma.$transaction([
      this.prisma.otpCode.update({
        where: { id: otp.id },
        data: { usedAt: new Date() },
      }),
      this.prisma.user.update({
        where: { id: user.id },
        data: {
          passwordHash,
          emailVerified: true,
          // Cabut token lama yang diterbitkan sebelum reset kata sandi.
          passwordChangedAt: new Date(),
        },
      }),
    ]);

    return {
      message:
        'Kata sandi berhasil direset. Silakan masuk dengan kata sandi baru.',
    };
  }

  /**
   * Masuk / daftar dengan Google ID token yang sudah diverifikasi server.
   * Email hanya diambil dari payload token, tidak pernah dari klien.
   */
  async masukDenganGoogle(dto: GoogleLoginDto) {
    const clientId = process.env.GOOGLE_CLIENT_ID?.trim();
    if (!clientId) {
      this.logger.error(
        'GOOGLE_CLIENT_ID belum diset; permintaan login Google ditolak.',
      );
      throw new UnauthorizedException(
        'Masuk dengan Google belum tersedia. Coba lagi nanti.',
      );
    }

    let payload;
    try {
      const client = new OAuth2Client(clientId);
      const ticket = await client.verifyIdToken({
        idToken: dto.idToken,
        audience: clientId,
      });
      payload = ticket.getPayload();
    } catch {
      throw new UnauthorizedException(
        'Token Google tidak valid atau sudah kedaluwarsa. Silakan coba lagi.',
      );
    }

    if (!payload || payload.email_verified !== true || !payload.email) {
      throw new UnauthorizedException(
        'Email akun Google belum terverifikasi.',
      );
    }

    const email = payload.email.trim().toLowerCase();
    let user: User | null = await this.prisma.user.findFirst({
      where: { email: { equals: email, mode: 'insensitive' } },
    });

    const peran = dto.peran ?? 'SISWA';

    if (user) {
      if (user.role === Role.ADMIN) {
        throw new ForbiddenException(
          'Akun admin tidak boleh masuk dengan Google.',
        );
      }
      this.pastikanPeranGoogleCocok(user, dto.peran);
      user = await this.tautkanAkunGoogle(user);
    } else {
      const namaGoogle =
        payload.name?.trim() || email.split('@')[0] || 'Pengguna JaFun';
      try {
        user = await this.prisma.user.create({
          data: {
            nama: namaGoogle,
            email,
            passwordHash: null,
            emailVerified: true,
            role: peran === 'GURU' ? Role.GURU : Role.SISWA,
          },
        });
      } catch (error) {
        // Balapan dua permintaan login Google untuk akun baru yang sama.
        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          error.code === 'P2002'
        ) {
          user = await this.prisma.user.findFirst({
            where: { email: { equals: email, mode: 'insensitive' } },
          });
          if (!user) throw error;
          if (user.role === Role.ADMIN) {
            throw new ForbiddenException(
              'Akun admin tidak boleh masuk dengan Google.',
            );
          }
          this.pastikanPeranGoogleCocok(user, dto.peran);
          user = await this.tautkanAkunGoogle(user);
        } else {
          throw error;
        }
      }
    }

    if (!user) {
      throw new UnauthorizedException('Gagal memuat akun Google.');
    }

    // Pemilik email terbukti lewat Google; bebaskan kunci percobaan sandi.
    this.catatSuksesLogin(email);
    const auth = await this.buildAuthResponse(user);
    return {
      ...auth,
      profilLengkap: this.isProfilLengkap(user),
    };
  }

  /**
   * Menautkan akun lokal ke Google. Bila email belum terverifikasi, akun itu
   * BELUM terbukti milik pengguna: siapa pun bisa mendaftar memakai email
   * korban dengan kata sandi sendiri. Karena itu, dalam satu transaksi kita
   * hapus kata sandi lama dan hanguskan semua OTP yang belum terpakai agar
   * penyerang tidak lagi bisa masuk dengan kata sandi yang ia buat.
   * Akun yang sudah terverifikasi tidak diubah kata sandinya.
   */
  /**
   * Menolak bila akun yang sudah ada berperan lain dari pintu yang dipilih.
   * Tidak berlaku bila klien lama tidak mengirim `peran`.
   */
  private pastikanPeranGoogleCocok(
    user: User,
    peran?: 'SISWA' | 'GURU',
  ): void {
    if (!peran) return;
    if (peran === 'GURU' && user.role !== Role.GURU) {
      throw this.peranTidakCocok(
        user.role === Role.SISWA
          ? 'Akun ini terdaftar sebagai siswa. Masuk lewat halaman siswa.'
          : 'Akun ini tidak dapat masuk sebagai guru.',
      );
    }
    if (peran === 'SISWA' && user.role !== Role.SISWA) {
      throw this.peranTidakCocok(
        user.role === Role.GURU
          ? 'Akun ini terdaftar sebagai guru. Masuk lewat halaman guru.'
          : 'Akun ini tidak dapat masuk sebagai siswa.',
      );
    }
  }

  private async tautkanAkunGoogle(user: User): Promise<User> {
    if (user.emailVerified) return user;

    const sekarang = new Date();
    const [diperbarui] = await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: user.id },
        data: { emailVerified: true, passwordHash: null },
      }),
      this.prisma.otpCode.updateMany({
        where: { userId: user.id, usedAt: null },
        data: { usedAt: sekarang },
      }),
    ]);
    return diperbarui;
  }

  /** Melengkapi data profil siswa sendiri (mis. akun Google). */
  async perbaruiProfil(userId: string, dto: UpdateProfilDto) {
    if (
      dto.nama === undefined &&
      dto.sekolah === undefined &&
      dto.kelas === undefined &&
      dto.nisn === undefined
    ) {
      throw new BadRequestException('Tidak ada data profil yang diubah.');
    }

    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new UnauthorizedException('Akun tidak ditemukan');
    }
    if (user.role !== Role.SISWA && user.role !== Role.GURU) {
      throw new ForbiddenException(
        'Hanya akun siswa dan guru yang dapat melengkapi profil ini.',
      );
    }
    if (
      user.role === Role.GURU &&
      (dto.nisn !== undefined || dto.kelas !== undefined)
    ) {
      throw new BadRequestException(
        'Guru hanya dapat memperbarui nama dan sekolah.',
      );
    }

    try {
      const updated = await this.prisma.user.update({
        where: { id: userId },
        data: {
          ...(dto.nama !== undefined ? { nama: dto.nama } : {}),
          ...(dto.sekolah !== undefined ? { sekolah: dto.sekolah } : {}),
          ...(user.role === Role.SISWA && dto.kelas !== undefined
            ? { kelas: dto.kelas }
            : {}),
          ...(user.role === Role.SISWA && dto.nisn !== undefined
            ? { nisn: dto.nisn }
            : {}),
        },
      });
      return {
        pesan: 'Profil berhasil diperbarui.',
        user: this.toPublicUser(updated),
      };
    } catch (error) {
      this.handleUniqueError(error);
    }
  }

  /** Memeriksa kode OTP verifikasi lalu menandai email terverifikasi. */
  async verifikasiOtp(dto: VerifyOtpDto) {
    const user = await this.prisma.user.findUnique({
      where: { email: dto.email.trim().toLowerCase() },
    });

    if (!user) {
      throw new BadRequestException('Kode verifikasi tidak valid');
    }

    if (user.emailVerified) {
      return this.buildAuthResponse(user);
    }

    const otp = await this.prisma.otpCode.findFirst({
      where: {
        userId: user.id,
        tujuan: OtpTujuan.VERIFIKASI,
        usedAt: null,
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!otp || otp.expiresAt.getTime() < Date.now()) {
      throw new BadRequestException(
        'Kode sudah kedaluwarsa. Minta kode baru.',
      );
    }

    const cocok = await bcrypt.compare(dto.kode.trim(), otp.codeHash);
    if (!cocok) {
      const percobaanBaru = otp.percobaan + 1;
      await this.prisma.otpCode.update({
        where: { id: otp.id },
        data: {
          percobaan: percobaanBaru,
          ...(percobaanBaru >= OTP_MAKS_PERCOBAAN
            ? { usedAt: new Date() }
            : {}),
        },
      });
      throw new BadRequestException('Kode verifikasi salah');
    }

    const [, terverifikasi] = await this.prisma.$transaction([
      this.prisma.otpCode.update({
        where: { id: otp.id },
        data: { usedAt: new Date() },
      }),
      this.prisma.user.update({
        where: { id: user.id },
        data: { emailVerified: true },
      }),
    ]);

    return this.buildAuthResponse(terverifikasi);
  }

  async kirimUlangOtp(dto: KirimUlangOtpDto) {
    const user = await this.prisma.user.findUnique({
      where: { email: dto.email.trim().toLowerCase() },
    });

    if (!user) {
      throw new BadRequestException('Email belum terdaftar');
    }
    if (user.emailVerified) {
      throw new BadRequestException('Email sudah terverifikasi');
    }

    const terakhir = await this.prisma.otpCode.findFirst({
      where: { userId: user.id, tujuan: OtpTujuan.VERIFIKASI },
      orderBy: { createdAt: 'desc' },
    });

    if (terakhir) {
      const selisih = Date.now() - terakhir.createdAt.getTime();
      if (selisih < OTP_JEDA_KIRIM_MS) {
        const sisa = Math.ceil((OTP_JEDA_KIRIM_MS - selisih) / 1000);
        throw new HttpException(
          `Tunggu ${sisa} detik sebelum meminta kode baru.`,
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
    }

    await this.kirimKodeOtp(user);
    return { pesan: 'Kode verifikasi baru sudah dikirim.' };
  }

  async me(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new UnauthorizedException('Akun tidak ditemukan');
    }
    return this.toPublicUser(user);
  }

  /** Field wajib profil yang harus terisi agar dianggap lengkap. */
  private isProfilLengkap(user: User): boolean {
    const field =
      user.role === Role.GURU
        ? [user.nama, user.sekolah]
        : [user.nama, user.sekolah, user.kelas, user.nisn];
    return field.every(
      (nilai) => typeof nilai === 'string' && nilai.trim().length > 0,
    );
  }

  /** Membuat kode verifikasi 6 angka, menyimpan hash-nya, lalu mengirim email. */
  private async kirimKodeOtp(user: User): Promise<void> {
    if (!user.email) {
      throw new BadRequestException('Akun ini belum punya email');
    }

    const kode = randomInt(0, 1_000_000).toString().padStart(6, '0');
    const codeHash = await bcrypt.hash(kode, SALT_ROUNDS);

    await this.prisma.otpCode.create({
      data: {
        userId: user.id,
        codeHash,
        tujuan: OtpTujuan.VERIFIKASI,
        expiresAt: new Date(Date.now() + OTP_BERLAKU_MS),
      },
    });

    await this.mail.kirimOtp(user.email, user.nama, kode);
  }

  private async verifyAndBuild(
    user: User,
    password: string,
    errorMessage: string,
    email: string,
    ip: string,
  ) {
    if (!user.passwordHash) {
      throw new UnauthorizedException(PESAN_AKUN_GOOGLE);
    }
    const valid = await bcrypt.compare(password, user.passwordHash);
    if (!valid) {
      this.catatGagalLogin(email, ip);
      throw new UnauthorizedException(errorMessage);
    }
    if (!user.emailVerified) {
      throw this.emailBelumVerifikasi();
    }
    this.catatSuksesLogin(email, ip);
    return this.buildAuthResponse(user);
  }

  private emailBelumVerifikasi(): ForbiddenException {
    return new ForbiddenException({
      statusCode: HttpStatus.FORBIDDEN,
      message: PESAN_BELUM_VERIFIKASI,
      kode: KODE_EMAIL_BELUM_VERIFIKASI,
    });
  }

  private peranTidakCocok(pesan: string): ForbiddenException {
    return new ForbiddenException({
      statusCode: HttpStatus.FORBIDDEN,
      message: pesan,
      kode: KODE_PERAN_TIDAK_COCOK,
    });
  }

  /** Menolak login bila email+IP atau email (global) sedang terkunci. */
  private pastikanTidakTerkunci(email: string, ip: string) {
    const sekarang = Date.now();
    this.periksaKunci(
      this.percobaanLoginGlobal,
      email,
      sekarang,
      PESAN_LOGIN_TERKUNCI,
    );
    this.periksaKunci(
      this.percobaanLogin,
      kunciLoginPerIp(email, ip),
      sekarang,
      PESAN_LOGIN_TERKUNCI,
    );
  }

  private periksaKunci(
    map: Map<string, PercobaanLogin>,
    kunci: string,
    sekarang: number,
    pesan: string,
  ) {
    const entri = map.get(kunci);
    if (!entri) return;

    if (entri.kunciSampai > sekarang) {
      throw new HttpException(pesan, HttpStatus.TOO_MANY_REQUESTS);
    }

    // Kunci atau jendela hitung sudah lewat: mulai dari nol lagi.
    if (entri.kunciSampai > 0 || entri.kedaluwarsa <= sekarang) {
      map.delete(kunci);
    }
  }

  private catatGagalLogin(email: string, ip: string) {
    const sekarang = Date.now();
    this.tambahGagal(
      this.percobaanLogin,
      kunciLoginPerIp(email, ip),
      sekarang,
      LOGIN_JENDELA_GAGAL_MS,
      LOGIN_MAKS_GAGAL,
      LOGIN_KUNCI_MS,
    );
    this.tambahGagal(
      this.percobaanLoginGlobal,
      email,
      sekarang,
      LOGIN_GLOBAL_JENDELA_GAGAL_MS,
      LOGIN_GLOBAL_MAKS_GAGAL,
      LOGIN_GLOBAL_KUNCI_MS,
    );
    this.bersihkanPercobaanLogin(sekarang);
  }

  private tambahGagal(
    map: Map<string, PercobaanLogin>,
    kunci: string,
    sekarang: number,
    jendelaMs: number,
    maksGagal: number,
    kunciMs: number,
  ) {
    let entri = map.get(kunci);

    if (
      !entri ||
      (entri.kunciSampai > 0 && entri.kunciSampai <= sekarang) ||
      entri.kedaluwarsa <= sekarang
    ) {
      entri = {
        gagal: 0,
        kunciSampai: 0,
        kedaluwarsa: sekarang + jendelaMs,
      };
    }

    entri.gagal += 1;
    entri.kedaluwarsa = sekarang + jendelaMs;
    if (entri.gagal >= maksGagal) {
      entri.kunciSampai = sekarang + kunciMs;
    }
    map.set(kunci, entri);
  }

  private catatSuksesLogin(email: string, ip?: string) {
    if (ip !== undefined) {
      this.percobaanLogin.delete(kunciLoginPerIp(email, ip));
    }
    // Login berhasil membuktikan pemilik email; reset penghitung global.
    this.percobaanLoginGlobal.delete(email);
  }

  /** Map dibersihkan berkala agar tidak tumbuh tanpa batas. */
  private bersihkanPercobaanLogin(sekarang: number) {
    if (this.percobaanLogin.size >= 100) {
      this.sapuMap(this.percobaanLogin, sekarang);
    }
    if (this.percobaanLoginGlobal.size >= 100) {
      this.sapuMap(this.percobaanLoginGlobal, sekarang);
    }
  }

  private sapuMap(map: Map<string, PercobaanLogin>, sekarang: number) {
    for (const [kunci, entri] of map) {
      const kedaluwarsa =
        entri.kunciSampai > 0 ? entri.kunciSampai : entri.kedaluwarsa;
      if (kedaluwarsa <= sekarang) map.delete(kunci);
    }
  }

  private async buildAuthResponse(user: User) {
    const accessToken = await this.jwt.signAsync({
      sub: user.id,
      role: user.role,
      nama: user.nama,
    });

    return { accessToken, user: this.toPublicUser(user) };
  }

  private toPublicUser(user: User) {
    return {
      id: user.id,
      nama: user.nama,
      email: user.email,
      nisn: user.nisn,
      sekolah: user.sekolah,
      kelas: user.kelas,
      role: user.role,
      emailVerified: user.emailVerified,
      totalPoin: user.totalPoin,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    };
  }

  private handleUniqueError(error: unknown): never {
    if (
      error instanceof Prisma.PrismaClientKnownRequestError &&
      error.code === 'P2002'
    ) {
      const target = Array.isArray(error.meta?.target)
        ? (error.meta.target as string[]).join(', ')
        : String(error.meta?.target ?? '');
      const pesan = target.includes('nisn')
        ? 'NISN sudah terdaftar'
        : 'Email sudah terdaftar';
      throw new ConflictException(pesan);
    }
    throw error;
  }
}
