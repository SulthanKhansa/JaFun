import {
  ConflictException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Prisma, Role, User } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../prisma/prisma.service';
import { LoginGuruDto } from './dto/login-guru.dto';
import { LoginSiswaDto } from './dto/login-siswa.dto';
import { RegisterGuruDto } from './dto/register-guru.dto';
import { RegisterSiswaDto } from './dto/register-siswa.dto';

const SALT_ROUNDS = 10;

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
  ) {}

  async registerSiswa(dto: RegisterSiswaDto) {
    const passwordHash = await bcrypt.hash(dto.password, SALT_ROUNDS);

    try {
      const user = await this.prisma.user.create({
        data: {
          nama: dto.nama.trim(),
          nisn: dto.nisn.trim(),
          kelas: dto.kelas.trim(),
          passwordHash,
          role: Role.SISWA,
        },
      });
      return this.buildAuthResponse(user);
    } catch (error) {
      this.handleUniqueError(error, 'NISN sudah terdaftar');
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
          role: Role.GURU,
        },
      });
      return this.buildAuthResponse(user);
    } catch (error) {
      this.handleUniqueError(error, 'Email sudah terdaftar');
    }
  }

  async loginSiswa(dto: LoginSiswaDto) {
    const user = await this.prisma.user.findUnique({
      where: { nisn: dto.nisn.trim() },
    });

    if (!user || user.role !== Role.SISWA) {
      throw new UnauthorizedException('NISN atau kata sandi salah');
    }

    return this.verifyAndBuild(
      user,
      dto.password,
      'NISN atau kata sandi salah',
    );
  }

  async loginGuru(dto: LoginGuruDto) {
    const user = await this.prisma.user.findUnique({
      where: { email: dto.email.trim().toLowerCase() },
    });

    if (!user || user.role !== Role.GURU) {
      throw new UnauthorizedException('Email atau kata sandi salah');
    }

    return this.verifyAndBuild(
      user,
      dto.password,
      'Email atau kata sandi salah',
    );
  }

  async me(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new UnauthorizedException('Akun tidak ditemukan');
    }
    return this.toPublicUser(user);
  }

  private async verifyAndBuild(
    user: User,
    password: string,
    errorMessage: string,
  ) {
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
      totalPoin: user.totalPoin,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    };
  }

  private handleUniqueError(error: unknown, message: string): never {
    if (
      error instanceof Prisma.PrismaClientKnownRequestError &&
      error.code === 'P2002'
    ) {
      throw new ConflictException(message);
    }
    throw error;
  }
}
