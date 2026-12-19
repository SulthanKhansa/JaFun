import { HttpException, HttpStatus, Injectable } from '@nestjs/common';
import { ThrottlerGuard } from '@nestjs/throttler';

/**
 * Throttler per pengguna terautentikasi.
 *
 * Harus dipasang SETELAH JwtAuthGuard (method-level @UseGuards setelah class
 * guard, atau urutan di array UseGuards) supaya `req.user` sudah terisi.
 * Penanda: user id bila tersedia, fallback ke IP untuk request anonim.
 */
@Injectable()
export class UserThrottlerGuard extends ThrottlerGuard {
  protected async getTracker(req: Record<string, any>): Promise<string> {
    return String(req.user?.sub ?? req.ip ?? 'tanpa-identitas');
  }

  protected async throwThrottlingException(): Promise<void> {
    throw new HttpException(
      'Terlalu banyak permintaan. Coba lagi beberapa saat lagi.',
      HttpStatus.TOO_MANY_REQUESTS,
    );
  }
}
