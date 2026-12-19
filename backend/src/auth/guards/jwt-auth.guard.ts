import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Role } from '@prisma/client';
import type { Request } from 'express';
import { PrismaService } from '../../prisma/prisma.service';

export interface JwtPayload {
  sub: string;
  role: Role;
  nama: string;
  iat?: number;
}

type RequestWithUser = Request & { user?: JwtPayload };

@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    private readonly jwtService: JwtService,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<RequestWithUser>();
    const [type, token] = request.headers.authorization?.split(' ') ?? [];

    if (type !== 'Bearer' || !token) {
      throw new UnauthorizedException('Token tidak ditemukan');
    }

    let payload: JwtPayload;
    try {
      payload = await this.jwtService.verifyAsync<JwtPayload>(token);
    } catch {
      throw new UnauthorizedException('Token tidak valid atau kedaluwarsa');
    }

    // Token yang diterbitkan sebelum reset kata sandi tidak boleh berlaku lagi.
    // passwordChangedAt = null berarti akun belum pernah reset: token tetap sah.
    const user = await this.prisma.user.findUnique({
      where: { id: payload.sub },
      select: { passwordChangedAt: true },
    });
    if (!user) {
      throw new UnauthorizedException('Token tidak valid atau kedaluwarsa');
    }
    if (user.passwordChangedAt) {
      // iat hanya presisi detik; bulatkan penanda agar token yang terbit pada
      // detik yang sama dengan reset tidak ikut ditolak.
      const diubahPadaDetik = Math.floor(user.passwordChangedAt.getTime() / 1000);
      if ((payload.iat ?? 0) < diubahPadaDetik) {
        throw new UnauthorizedException(
          'Sesi sudah berakhir. Silakan masuk kembali.',
        );
      }
    }

    request.user = payload;
    return true;
  }
}
