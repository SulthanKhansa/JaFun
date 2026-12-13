import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Prisma, Role, User } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { randomInt } from 'crypto';
import { MailService } from '../mail/mail.service';
import { PrismaService } from '../prisma/prisma.service';
import { KirimUlangOtpDto } from './dto/kirim-ulang-otp.dto';
import { LoginAdminDto } from './dto/login-admin.dto';
import { LoginGuruDto } from './dto/login-guru.dto';
import { LoginSiswaDto } from './dto/login-siswa.dto';
import { RegisterGuruDto } from './dto/register-guru.dto';
import { RegisterSiswaDto } from './dto/register-siswa.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';

const SALT_ROUNDS = 10;
const OTP_BERLAKU_MS = 5 * 60 * 1000;
const OTP_JEDA_KIRIM_MS = 60 * 1000;

@Injectable()
export class AuthService {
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
          emailVerified: true,
          role: Role.GURU,
        },
      });
      return this.buildAuthResponse(user);
    } catch (error) {
      this.handleUniqueError(error);
    }
  }

  async loginSiswa(dto: LoginSiswaDto) {
    const user = await this.prisma.user.findUnique({
      where: { email: dto.email.trim().toLowerCase() },
    });

    if (!user || user.role !== Role.SISWA || !user.passwordHash) {
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    const valid = await bcrypt.compare(dto.password, user.passwordHash);
    if (!valid) {
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    if (!user.emailVerified) {
      throw new ForbiddenException(
        'Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu.',
      );
    }

    return this.buildAuthResponse(user);
  }

  async loginGuru(dto: LoginGuruDto) {
    const user = await this.prisma.user.findUnique({
      where: { email: dto.email.trim().toLowerCase() },
    });

    if (!user || user.role !== Role.GURU) {
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    return this.verifyAndBuild(user, dto.password, 'Email atau kata sandi salah');
  }

  async loginAdmin(dto: LoginAdminDto) {
    const user = await this.prisma.user.findUnique({
      where: { email: dto.email.trim().toLowerCase() },
    });

    if (!user || user.role !== Role.ADMIN) {
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    return this.verifyAndBuild(user, dto.password, 'Email atau kata sandi salah');
  }

  /** Memeriksa kode OTP lalu menandai email terverifikasi. */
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
      where: { userId: user.id, usedAt: null },
      orderBy: { createdAt: 'desc' },
    });

    if (!otp || otp.expiresAt.getTime() < Date.now()) {
      throw new BadRequestException(
        'Kode sudah kedaluwarsa. Minta kode baru.',
      );
    }

    const cocok = await bcrypt.compare(dto.kode.trim(), otp.codeHash);
    if (!cocok) {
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
      where: { userId: user.id },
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

  /** Membuat kode 6 angka, menyimpan hash-nya, lalu mengirim lewat email. */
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
        expiresAt: new Date(Date.now() + OTP_BERLAKU_MS),
      },
    });

    await this.mail.kirimOtp(user.email, user.nama, kode);
  }

  private async verifyAndBuild(
    user: User,
    password: string,
    errorMessage: string,
  ) {
    if (!user.passwordHash) {
      throw new UnauthorizedException(errorMessage);
    }
    const valid = await bcrypt.compare(password, user.passwordHash);
    if (!valid) {
      throw new UnauthorizedException(errorMessage);
    }
    return this.buildAuthResponse(user);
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
