import { INestApplication, ValidationPipe } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { Test } from '@nestjs/testing';
import { ThrottlerModule } from '@nestjs/throttler';
import request from 'supertest';
import { PrismaService } from '../prisma/prisma.service';
import { AuthController } from './auth.controller';
import { AuthService } from './auth.service';
import { JwtAuthGuard } from './guards/jwt-auth.guard';

describe('AuthController', () => {
  let app: INestApplication;
  let authService: Record<string, jest.Mock>;

  beforeEach(async () => {
    authService = {
      registerSiswa: jest.fn(),
      registerGuru: jest.fn(),
      verifikasiOtp: jest.fn(),
      kirimUlangOtp: jest.fn(),
      loginSiswa: jest.fn(),
      loginGuru: jest.fn(),
      loginAdmin: jest.fn().mockResolvedValue({ accessToken: 'token' }),
      lupaPassword: jest.fn().mockResolvedValue({ message: 'netral' }),
      resetPassword: jest.fn().mockResolvedValue({ message: 'berhasil' }),
      masukDenganGoogle: jest
        .fn()
        .mockResolvedValue({ accessToken: 'token', user: {}, profilLengkap: false }),
      perbaruiProfil: jest.fn(),
      me: jest.fn(),
    };

    const moduleRef = await Test.createTestingModule({
      imports: [
        ThrottlerModule.forRoot([
          { name: 'default', ttl: 60_000, limit: 10 },
        ]),
      ],
      controllers: [AuthController],
      providers: [
        { provide: AuthService, useValue: authService },
        { provide: JwtService, useValue: { verifyAsync: jest.fn() } },
        { provide: PrismaService, useValue: { user: { findUnique: jest.fn() } } },
        JwtAuthGuard,
      ],
    }).compile();

    app = moduleRef.createNestApplication();
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    await app.init();
  });

  afterEach(async () => {
    await app.close();
  });

  it('POST /auth/lupa-password selalu 200 dengan body netral', async () => {
    const res = await request(app.getHttpServer())
      .post('/auth/lupa-password')
      .send({ email: 'tidakada@contoh.com' })
      .expect(200);
    expect(res.body).toEqual({ message: 'netral' });
    expect(authService.lupaPassword).toHaveBeenCalledWith({
      email: 'tidakada@contoh.com',
    });
  });

  it('POST /auth/lupa-password menolak email tidak valid lewat validasi DTO', async () => {
    await request(app.getHttpServer())
      .post('/auth/lupa-password')
      .send({ email: 'bukan-email' })
      .expect(400);
    expect(authService.lupaPassword).not.toHaveBeenCalled();
  });

  it('POST /auth/reset-password memvalidasi kode 6 digit dan panjang sandi', async () => {
    await request(app.getHttpServer())
      .post('/auth/reset-password')
      .send({
        email: 'budi@contoh.com',
        kode: '123',
        passwordBaru: 'sandiBaru123',
      })
      .expect(400);
    await request(app.getHttpServer())
      .post('/auth/reset-password')
      .send({
        email: 'budi@contoh.com',
        kode: '123456',
        passwordBaru: '123',
      })
      .expect(400);
    expect(authService.resetPassword).not.toHaveBeenCalled();

    const res = await request(app.getHttpServer())
      .post('/auth/reset-password')
      .send({
        email: 'budi@contoh.com',
        kode: '123456',
        passwordBaru: 'sandiBaru123',
      })
      .expect(200);
    expect(res.body).toEqual({ message: 'berhasil' });
  });

  it('POST /auth/google memvalidasi idToken dan membalas 200', async () => {
    await request(app.getHttpServer())
      .post('/auth/google')
      .send({})
      .expect(400);
    expect(authService.masukDenganGoogle).not.toHaveBeenCalled();

    await request(app.getHttpServer())
      .post('/auth/google')
      .send({ idToken: 'id-token' })
      .expect(200);
    expect(authService.masukDenganGoogle).toHaveBeenCalledWith({
      idToken: 'id-token',
    });
  });

  it('login siswa dari IP yang sama tidak diblokir sampai 30 permintaan', async () => {
    authService.loginSiswa.mockResolvedValue({ accessToken: 'token' });
    for (let i = 0; i < 30; i++) {
      await request(app.getHttpServer())
        .post('/auth/login/siswa')
        .send({ email: 'siswa@jafun.test', password: 'SiswaJaFun123' })
        .expect(200);
    }
  });

  it('membatasi login admin menjadi 10 permintaan per menit per IP', async () => {
    for (let i = 0; i < 10; i++) {
      await request(app.getHttpServer())
        .post('/auth/login/admin')
        .send({ email: 'admin@jafun.test', password: 'AdminJaFun123' })
        .expect(200);
    }
    await request(app.getHttpServer())
      .post('/auth/login/admin')
      .send({ email: 'admin@jafun.test', password: 'AdminJaFun123' })
      .expect(429);
  });
});
