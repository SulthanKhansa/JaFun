import { Injectable, Logger, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Resend } from 'resend';

/**
 * Pengiriman email transaksional lewat Resend.
 *
 * `MAIL_FROM` harus memakai domain yang sudah diverifikasi di Resend.
 * Selama domain belum ada, alamat `onboarding@resend.dev` hanya bisa
 * mengirim ke email pemilik akun Resend (batasan Resend, bukan bug kita).
 *
 * Kode OTP tidak pernah ditulis ke log (termasuk log produksi).
 */
@Injectable()
export class MailService {
  private readonly logger = new Logger(MailService.name);
  private readonly resend: Resend | null;
  private readonly from: string;

  constructor(private readonly config: ConfigService) {
    const apiKey = this.config.get<string>('RESEND_API_KEY');
    this.resend = apiKey ? new Resend(apiKey) : null;
    this.from =
      this.config.get<string>('MAIL_FROM') ?? 'JaFun <onboarding@resend.dev>';

    if (!this.resend) {
      this.logger.warn(
        'RESEND_API_KEY belum diisi. Email (termasuk OTP) tidak dikirim.',
      );
    }
  }

  /** Kode verifikasi pendaftaran (berlaku 5 menit). */
  async kirimOtp(to: string, nama: string, kode: string): Promise<void> {
    const html = `
      <div style="font-family:Segoe UI,Arial,sans-serif;background:#FFF3D6;padding:32px">
        <div style="max-width:480px;margin:0 auto;background:#ffffff;border:3px solid #FFE3A3;border-radius:24px;padding:28px">
          <h2 style="margin:0 0 8px;color:#E08A00;font-size:26px">Halo, ${escapeHtml(nama)}!</h2>
          <p style="color:#5A4A3A;font-size:15px;line-height:1.6;margin:0 0 20px">
            Ini kode verifikasi email JaFun kamu. Masukkan kode ini di aplikasi
            untuk menyelesaikan pendaftaran.
          </p>
          <div style="background:#FFF8E8;border:2px dashed #FFB400;border-radius:18px;padding:18px;text-align:center">
            <span style="font-size:34px;font-weight:800;letter-spacing:10px;color:#5A4A3A">${kode}</span>
          </div>
          <p style="color:#8a7b6c;font-size:13px;line-height:1.6;margin:18px 0 0">
            Kode berlaku 5 menit dan hanya bisa dipakai sekali.
            Kalau kamu tidak merasa mendaftar di JaFun, abaikan email ini.
          </p>
        </div>
      </div>
    `;

    await this.kirimEmail(
      to,
      `Kode verifikasi JaFun: ${kode}`,
      html,
      'Gagal mengirim email verifikasi. Coba lagi beberapa saat lagi.',
    );
  }

  /** Kode reset kata sandi (berlaku 10 menit). */
  async kirimKodeReset(to: string, nama: string, kode: string): Promise<void> {
    const html = `
      <div style="font-family:Segoe UI,Arial,sans-serif;background:#FFF3D6;padding:32px">
        <div style="max-width:480px;margin:0 auto;background:#ffffff;border:3px solid #FFE3A3;border-radius:24px;padding:28px">
          <h2 style="margin:0 0 8px;color:#E08A00;font-size:26px">Halo, ${escapeHtml(nama)}!</h2>
          <p style="color:#5A4A3A;font-size:15px;line-height:1.6;margin:0 0 20px">
            Kami menerima permintaan untuk mengatur ulang kata sandi akun JaFun
            kamu. Masukkan kode berikut di aplikasi untuk membuat kata sandi baru.
          </p>
          <div style="background:#FFF8E8;border:2px dashed #FFB400;border-radius:18px;padding:18px;text-align:center">
            <span style="font-size:34px;font-weight:800;letter-spacing:10px;color:#5A4A3A">${kode}</span>
          </div>
          <p style="color:#8a7b6c;font-size:13px;line-height:1.6;margin:18px 0 0">
            Kode reset berlaku 10 menit dan hanya bisa dipakai sekali.
            Kalau kamu tidak meminta reset kata sandi, abaikan email ini dan
            kata sandi lamamu tetap aman.
          </p>
        </div>
      </div>
    `;

    await this.kirimEmail(
      to,
      `Kode reset kata sandi JaFun: ${kode}`,
      html,
      'Gagal mengirim email reset kata sandi. Coba lagi beberapa saat lagi.',
    );
  }

  private async kirimEmail(
    to: string,
    subject: string,
    html: string,
    pesanGagal: string,
  ): Promise<void> {
    if (!this.resend) {
      this.logger.warn(`RESEND_API_KEY belum diisi; email ke ${to} tidak dikirim.`);
      return;
    }

    const { error } = await this.resend.emails.send({
      from: this.from,
      to,
      subject,
      html,
    });

    if (error) {
      this.logger.error(`Resend gagal mengirim ke ${to}: ${error.message}`);
      throw new ServiceUnavailableException(pesanGagal);
    }
  }
}

function escapeHtml(teks: string): string {
  return teks
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}
