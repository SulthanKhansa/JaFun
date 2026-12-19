import { ExecutionContext, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Role } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { JwtAuthGuard, type JwtPayload } from './jwt-auth.guard';

function buatContext(): ExecutionContext {
  return {
    switchToHttp: () => ({
      getRequest: () => ({ headers: { authorization: 'Bearer token-uji' } }),
    }),
  } as unknown as ExecutionContext;
}

describe('JwtAuthGuard', () => {
  let jwt: { verifyAsync: jest.Mock };
  let prisma: { user: { findUnique: jest.Mock } };
  let guard: JwtAuthGuard;

  const payload: JwtPayload = {
    sub: 'user-1',
    role: Role.SISWA,
    nama: 'Budi',
    iat: 1_700_000_000,
  };

  beforeEach(() => {
    jwt = { verifyAsync: jest.fn().mockResolvedValue(payload) };
    prisma = { user: { findUnique: jest.fn() } };
    guard = new JwtAuthGuard(
      jwt as unknown as JwtService,
      prisma as unknown as PrismaService,
    );
  });

  it('menerima token bila passwordChangedAt masih null', async () => {
    prisma.user.findUnique.mockResolvedValue({ passwordChangedAt: null });
    await expect(guard.canActivate(buatContext())).resolves.toBe(true);
  });

  it('menolak token yang terbit sebelum reset kata sandi', async () => {
    prisma.user.findUnique.mockResolvedValue({
      passwordChangedAt: new Date((payload.iat! + 60) * 1000),
    });
    await expect(guard.canActivate(buatContext())).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
  });

  it('menerima token yang terbit setelah reset kata sandi', async () => {
    prisma.user.findUnique.mockResolvedValue({
      passwordChangedAt: new Date((payload.iat! - 60) * 1000),
    });
    await expect(guard.canActivate(buatContext())).resolves.toBe(true);
  });

  it('menolak token milik akun yang sudah tidak ada', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    await expect(guard.canActivate(buatContext())).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
  });
});
