import { Logger, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { JwtModule } from '@nestjs/jwt';
import { MailModule } from '../mail/mail.module';
import { AkunKedaluwarsaService } from './akun-kedaluwarsa.service';
import { AuthController } from './auth.controller';
import { AuthService } from './auth.service';
import { JwtAuthGuard } from './guards/jwt-auth.guard';
import { RolesGuard } from './guards/roles.guard';
import { UserThrottlerGuard } from './guards/user-throttler.guard';

const JWT_SECRET_BAWAAN = 'dev-secret-jafun';
const JWT_SECRET_CONTOH = 'dev-secret-jafun-change-me';
const PANJANG_MINIMUM = 32;

/**
 * Menentukan JWT_SECRET yang dipakai JwtModule.
 * Di produksi nilai kosong, < 32 karakter, atau nilai bawaan/contoh membuat
 * aplikasi gagal start (fail-fast) tanpa pernah mencetak nilai rahasianya.
 * Di luar produksi nilai bawaan masih boleh dipakai dengan peringatan log.
 */
export function resolusiJwtSecret(config: ConfigService): string {
  const logger = new Logger('AuthModule');
  const produksi = config.get<string>('NODE_ENV') === 'production';
  const mentah = (config.get<string>('JWT_SECRET') ?? '').trim();
  const nilaiLemah =
    !mentah ||
    mentah.length < PANJANG_MINIMUM ||
    mentah === JWT_SECRET_BAWAAN ||
    mentah === JWT_SECRET_CONTOH;

  if (produksi && nilaiLemah) {
    throw new Error(
      'JWT_SECRET tidak valid untuk produksi: wajib diisi nilai acak minimal 32 karakter dan bukan nilai bawaan. Buat dengan: openssl rand -base64 48',
    );
  }

  if (nilaiLemah) {
    logger.warn(
      'JWT_SECRET kosong/lemah: memakai nilai bawaan khusus pengembangan. Jangan dipakai di produksi.',
    );
    return JWT_SECRET_BAWAAN;
  }

  return mentah;
}

@Module({
  imports: [
    MailModule,
    JwtModule.registerAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        secret: resolusiJwtSecret(config),
        signOptions: { expiresIn: '7d' },
      }),
    }),
  ],
  controllers: [AuthController],
  providers: [
    AuthService,
    AkunKedaluwarsaService,
    JwtAuthGuard,
    RolesGuard,
    UserThrottlerGuard,
  ],
  exports: [
    AuthService,
    JwtAuthGuard,
    RolesGuard,
    UserThrottlerGuard,
    JwtModule,
  ],
})
export class AuthModule {}
