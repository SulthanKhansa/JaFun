import { ExecutionContext, INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { ThrottlerModule } from '@nestjs/throttler';
import { Role } from '@prisma/client';
import request from 'supertest';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { UserThrottlerGuard } from '../auth/guards/user-throttler.guard';
import { THROTTLER_APP } from '../common/throttler.config';
import { ChatbotController } from './chatbot.controller';
import { ChatbotService } from './chatbot.service';

describe('Throttle chatbot per user', () => {
  let app: INestApplication;
  let chatbotService: { tanya: jest.Mock; riwayat: jest.Mock; hapusRiwayat: jest.Mock };

  beforeEach(async () => {
    chatbotService = {
      tanya: jest.fn().mockResolvedValue({ jawaban: 'halo' }),
      riwayat: jest.fn(),
      hapusRiwayat: jest.fn(),
    };

    const jwtPalsu: JwtAuthGuard = {
      canActivate: (context: ExecutionContext) => {
        const req = context.switchToHttp().getRequest<{
          headers: Record<string, string | undefined>;
          user?: unknown;
        }>();
        const sub = req.headers['x-user-id'];
        if (!sub) return false;
        req.user = { sub, role: Role.SISWA, nama: 'Uji' };
        return true;
      },
    } as unknown as JwtAuthGuard;

    const moduleRef = await Test.createTestingModule({
      imports: [ThrottlerModule.forRoot([...THROTTLER_APP])],
      controllers: [ChatbotController],
      providers: [
        { provide: ChatbotService, useValue: chatbotService },
        RolesGuard,
        UserThrottlerGuard,
      ],
    })
      .overrideGuard(JwtAuthGuard)
      .useValue(jwtPalsu)
      .compile();

    app = moduleRef.createNestApplication();
    await app.init();
  });

  afterEach(async () => {
    await app.close();
  });

  it('permintaan ke-16 user yang sama dalam semenit kena 429, user lain dari IP sama tetap lolos', async () => {
    for (let i = 0; i < 15; i++) {
      await request(app.getHttpServer())
        .post('/chatbot/tanya')
        .set('x-user-id', 'siswa-a')
        .send({ pesan: 'halo' })
        .expect(201);
    }

    const ditolak = await request(app.getHttpServer())
      .post('/chatbot/tanya')
      .set('x-user-id', 'siswa-a')
      .send({ pesan: 'halo' })
      .expect(429);
    expect(ditolak.body.message).toBe(
      'Terlalu banyak permintaan. Coba lagi beberapa saat lagi.',
    );
    expect(chatbotService.tanya).toHaveBeenCalledTimes(15);

    await request(app.getHttpServer())
      .post('/chatbot/tanya')
      .set('x-user-id', 'siswa-b')
      .send({ pesan: 'halo' })
      .expect(201);
    expect(chatbotService.tanya).toHaveBeenCalledTimes(16);
  });
});
