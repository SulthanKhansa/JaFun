import { ConfigModule, ConfigService } from '@nestjs/config';
import { Test } from '@nestjs/testing';
import { ThrottlerModule } from '@nestjs/throttler';
import { THROTTLER_APP } from '../common/throttler.config';
import { PrismaModule } from '../prisma/prisma.module';
import { AuthModule, resolusiJwtSecret } from './auth.module';

function configDari(nilai: Record<string, string | undefined>): ConfigService {
  return {
    get: (kunci: string) => nilai[kunci],
  } as unknown as ConfigService;
}

describe('JWT_SECRET', () => {
  it('menolak secret kosong di produksi dengan pesan jelas tanpa nilai rahasia', () => {
    expect(() =>
      resolusiJwtSecret(configDari({ NODE_ENV: 'production' })),
    ).toThrow(/JWT_SECRET tidak valid untuk produksi/);
  });

  it('menolak secret pendek dan nilai contoh di produksi', () => {
    expect(() =>
      resolusiJwtSecret(
        configDari({ NODE_ENV: 'production', JWT_SECRET: 'pendek' }),
      ),
    ).toThrow(/minimal 32 karakter/);
    expect(() =>
      resolusiJwtSecret(
        configDari({
          NODE_ENV: 'production',
          JWT_SECRET: 'dev-secret-jafun-change-me',
        }),
      ),
    ).toThrow(/bukan nilai bawaan/);
    expect(() =>
      resolusiJwtSecret(
        configDari({ NODE_ENV: 'production', JWT_SECRET: 'dev-secret-jafun' }),
      ),
    ).toThrow(/bukan nilai bawaan/);
  });

  it('menerima secret acak >= 32 karakter di produksi', () => {
    const rahasia = 'rahasia-acak-panjang-sekali-untuk-uji-1234567890';
    expect(
      resolusiJwtSecret(
        configDari({ NODE_ENV: 'production', JWT_SECRET: rahasia }),
      ),
    ).toBe(rahasia);
  });

  it('di non-produksi memakai nilai bawaan bila secret kosong', () => {
    expect(
      resolusiJwtSecret(configDari({ NODE_ENV: 'development' })),
    ).toBe('dev-secret-jafun');
  });

  it('AuthModule gagal dibuat di produksi tanpa secret yang layak', async () => {
    const envAwal = {
      NODE_ENV: process.env.NODE_ENV,
      JWT_SECRET: process.env.JWT_SECRET,
    };
    process.env.NODE_ENV = 'production';
    delete process.env.JWT_SECRET;
    try {
      await expect(
        Test.createTestingModule({
          imports: [
            ConfigModule.forRoot({ ignoreEnvFile: true, isGlobal: true }),
            ThrottlerModule.forRoot([...THROTTLER_APP]),
            PrismaModule,
            AuthModule,
          ],
        }).compile(),
      ).rejects.toThrow(/JWT_SECRET tidak valid untuk produksi/);
    } finally {
      if (envAwal.NODE_ENV === undefined) delete process.env.NODE_ENV;
      else process.env.NODE_ENV = envAwal.NODE_ENV;
      if (envAwal.JWT_SECRET === undefined) delete process.env.JWT_SECRET;
      else process.env.JWT_SECRET = envAwal.JWT_SECRET;
    }
  });

  it('AuthModule bisa dibuat di produksi dengan secret acak yang layak', async () => {
    const envAwal = {
      NODE_ENV: process.env.NODE_ENV,
      JWT_SECRET: process.env.JWT_SECRET,
    };
    process.env.NODE_ENV = 'production';
    process.env.JWT_SECRET = 'rahasia-acak-panjang-sekali-untuk-uji-1234567890';
    try {
      const moduleRef = await Test.createTestingModule({
        imports: [
          ConfigModule.forRoot({ ignoreEnvFile: true, isGlobal: true }),
          ThrottlerModule.forRoot([...THROTTLER_APP]),
          PrismaModule,
          AuthModule,
        ],
      }).compile();
      await moduleRef.close();
    } finally {
      if (envAwal.NODE_ENV === undefined) delete process.env.NODE_ENV;
      else process.env.NODE_ENV = envAwal.NODE_ENV;
      if (envAwal.JWT_SECRET === undefined) delete process.env.JWT_SECRET;
      else process.env.JWT_SECRET = envAwal.JWT_SECRET;
    }
  });
});
