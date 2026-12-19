import { ExecutionContext, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Role } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { JwtAuthGuard, type JwtPayload } from './jwt-auth.guard';

interface RequestUji {
  headers: { authorization: string };
  user?: JwtPayload;
}

function buatContext(req: RequestUji = { headers: { authorization: 'Bearer token-uji' } }): {
  context: ExecutionContext;
  req: RequestUji;
} {
  return {
    req,
    context: {
      switchToHttp: () => ({
        getRequest: () => req,
      }),
    } as unknown as ExecutionContext,
  };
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

  function dataUser(override: Record<string, unknown> = {}) {
    return {
      passwordChangedAt: null,
      role: payload.role,
      nama: payload.nama,
      ...override,
    };
  }

  beforeEach(() => {
    jwt = { verifyAsync: jest.fn().mockResolvedValue(payload) };
    prisma = { user: { findUnique: jest.fn() } };
    guard = new JwtAuthGuard(
      jwt as unknown as JwtService,
      prisma as unknown as PrismaService,
    );
  });

  it('menerima token bila passwordChangedAt masih null dan mengisi user dari database', async () => {
    prisma.user.findUnique.mockResolvedValue(
      dataUser({ nama: 'Budi Baru' }),
    );
    const { context, req } = buatContext();

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(prisma.user.findUnique).toHaveBeenCalledTimes(1);
    expect(prisma.user.findUnique).toHaveBeenCalledWith({
      where: { id: payload.sub },
      select: { passwordChangedAt: true, role: true, nama: true },
    });
    expect(req.user).toEqual({
      ...payload,
      role: Role.SISWA,
      nama: 'Budi Baru',
    });
  });

  it('menolak token yang terbit sebelum reset kata sandi', async () => {
    prisma.user.findUnique.mockResolvedValue(
      dataUser({
        passwordChangedAt: new Date((payload.iat! + 60) * 1000),
      }),
    );
    const { context } = buatContext();
    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
  });

  it('menerima token yang terbit setelah reset kata sandi', async () => {
    prisma.user.findUnique.mockResolvedValue(
      dataUser({
        passwordChangedAt: new Date((payload.iat! - 60) * 1000),
      }),
    );
    const { context } = buatContext();
    await expect(guard.canActivate(context)).resolves.toBe(true);
  });

  it('menolak token milik akun yang sudah tidak ada', async () => {
    prisma.user.findUnique.mockResolvedValue(null);
    const { context } = buatContext();
    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
  });

  it('menolak token ADMIN bila role di database sudah berubah menjadi SISWA', async () => {
    jwt.verifyAsync.mockResolvedValue({ ...payload, role: Role.ADMIN });
    prisma.user.findUnique.mockResolvedValue(dataUser({ role: Role.SISWA }));
    const { context, req } = buatContext();

    await expect(guard.canActivate(context)).rejects.toThrow(
      new UnauthorizedException(
        'Peran akun sudah berubah. Silakan masuk kembali.',
      ),
    );
    expect(prisma.user.findUnique).toHaveBeenCalledTimes(1);
    expect(req.user).toBeUndefined();
  });

  it('meloloskan token ADMIN bila role di database masih ADMIN', async () => {
    jwt.verifyAsync.mockResolvedValue({ ...payload, role: Role.ADMIN });
    prisma.user.findUnique.mockResolvedValue(dataUser({ role: Role.ADMIN }));
    const { context, req } = buatContext();

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(req.user?.role).toBe(Role.ADMIN);
  });
});
