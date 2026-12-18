import { Logger, ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from './app.module';

async function bootstrap() {
  const logger = new Logger('Bootstrap');
  const app = await NestFactory.create<NestExpressApplication>(AppModule);

  // Di belakang proxy Render: req.ip harus memakai IP klien asli agar rate
  // limit bekerja per pengguna, bukan per alamat proxy.
  app.set('trust proxy', 1);

  const corsOrigins = (process.env.CORS_ORIGINS ?? '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);

  if (corsOrigins.length === 0) {
    logger.warn(
      'CORS_ORIGINS kosong: semua origin diizinkan (perilaku lama). Set CORS_ORIGINS di produksi.',
    );
    app.enableCors({ origin: true });
  } else {
    app.enableCors({ origin: corsOrigins });
    logger.log(`CORS diizinkan untuk ${corsOrigins.length} origin.`);
  }

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );

  await app.listen(process.env.PORT ?? 3000);
}
void bootstrap();
