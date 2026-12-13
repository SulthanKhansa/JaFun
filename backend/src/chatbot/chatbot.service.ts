import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ChatRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { TanyaDto } from './dto/tanya.dto';

const FALLBACK_JAWABAN =
  'Maaf, layanan chatbot sedang sibuk atau tidak tersedia. ' +
  'Coba tanya lagi beberapa saat lagi, ya.';

@Injectable()
export class ChatbotService {
  private readonly logger = new Logger(ChatbotService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
  ) {}

  async tanya(userId: string, dto: TanyaDto) {
    await this.prisma.chatMessage.create({
      data: { userId, role: ChatRole.USER, pesan: dto.pesan },
    });

    let jawaban: string;
    let mode: 'live' | 'fallback' = 'live';

    try {
      jawaban = await this.panggilGradio(dto.pesan);
    } catch (error) {
      mode = 'fallback';
      jawaban = FALLBACK_JAWABAN;
      this.logger.warn(
        `Chatbot gagal: ${error instanceof Error ? error.message : String(error)}`,
      );
    }

    const assistant = await this.prisma.chatMessage.create({
      data: { userId, role: ChatRole.ASSISTANT, pesan: jawaban },
    });

    return {
      id: assistant.id,
      jawaban,
      mode,
      createdAt: assistant.createdAt,
    };
  }

  async riwayat(userId: string) {
    const pesan = await this.prisma.chatMessage.findMany({
      where: { userId },
      orderBy: { createdAt: 'asc' },
      select: { id: true, role: true, pesan: true, createdAt: true },
    });
    return { jumlah: pesan.length, pesan };
  }

  async hapusRiwayat(userId: string) {
    const hasil = await this.prisma.chatMessage.deleteMany({
      where: { userId },
    });
    return { dihapus: hasil.count };
  }

  private get baseUrl() {
    return (
      this.config.get<string>('CHATBOT_URL') ??
      'https://sulthankhansa-javanese-ai-service.hf.space'
    ).replace(/\/+$/, '');
  }

  /**
   * Gradio 5 mendukung /gradio_api/call/<fn> (stabil) dan
   * /gradio_api/call/v2/<fn> (versi baru). Coba satu per satu; sebagian
   * deployment hanya menyediakan salah satunya, dan endpoint yang tidak
   * dipakai bisa membalas 404 maupun 500.
   */
  private async panggilGradio(pesan: string): Promise<string> {
    const kandidat = [
      { post: `${this.baseUrl}/gradio_api/call/tanya`, get: (id: string) => `${this.baseUrl}/gradio_api/call/tanya/${id}` },
      { post: `${this.baseUrl}/gradio_api/call/v2/tanya`, get: (id: string) => `${this.baseUrl}/gradio_api/call/v2/tanya/${id}` },
    ];

    let lastError: unknown;
    for (const endpoint of kandidat) {
      try {
        const eventId = await this.kirimPesan(endpoint.post, pesan);
        return await this.ambilHasil(endpoint.get(eventId));
      } catch (error) {
        lastError = error;
        this.logger.warn(
          `Endpoint ${endpoint.post} gagal: ${
            error instanceof Error ? error.message : String(error)
          }`,
        );
      }
    }

    throw lastError instanceof Error
      ? lastError
      : new Error('Endpoint chatbot tidak ditemukan');
  }

  private async kirimPesan(url: string, pesan: string): Promise<string> {
    const response = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ data: [pesan] }),
      signal: AbortSignal.timeout(15_000),
    });

    if (response.status === 404) {
      throw new EndpointTidakAda();
    }
    if (!response.ok) {
      throw new Error(`Chatbot membalas HTTP ${response.status}`);
    }

    const body = (await response.json()) as { event_id?: string };
    if (!body.event_id) {
      throw new Error('Chatbot tidak mengembalikan event_id');
    }
    return body.event_id;
  }

  private async ambilHasil(url: string): Promise<string> {
    const response = await fetch(url, {
      headers: { Accept: 'text/event-stream' },
      signal: AbortSignal.timeout(50_000),
    });

    if (!response.ok) {
      throw new Error(`Stream chatbot membalas HTTP ${response.status}`);
    }

    const teks = await response.text();
    let hasil = '';
    let event = '';

    for (const baris of teks.split(/\r?\n/)) {
      const line = baris.trim();
      if (line.startsWith('event:')) {
        event = line.slice(6).trim();
        continue;
      }
      if (!line.startsWith('data:')) continue;

      const data = line.slice(5).trim();
      if (!data || data === '[DONE]') continue;

      const isi = this.ekstrakTeks(data);
      if (event === 'error') {
        throw new Error(isi || 'Chatbot mengembalikan error');
      }
      if (isi) hasil = isi;
    }

    if (!hasil) {
      throw new Error('Chatbot tidak mengembalikan jawaban');
    }
    return hasil;
  }

  /** Data SSE Gradio berbentuk JSON array/objek/string. */
  private ekstrakTeks(data: string): string {
    try {
      const parsed: unknown = JSON.parse(data);
      if (typeof parsed === 'string') return parsed;
      if (Array.isArray(parsed)) {
        if (parsed.length === 0) return '';
        return parsed.map((item) => this.keTeks(item)).filter(Boolean).join('\n');
      }
      if (parsed && typeof parsed === 'object') {
        const obj = parsed as Record<string, unknown>;
        if (typeof obj.data === 'string') return obj.data;
        if (Array.isArray(obj.data)) {
          return obj.data.map((item) => this.keTeks(item)).filter(Boolean).join('\n');
        }
        if (typeof obj.message === 'string') return obj.message;
      }
      return '';
    } catch {
      return data.replace(/^"|"$/g, '');
    }
  }

  private keTeks(item: unknown): string {
    if (typeof item === 'string') return item;
    if (item && typeof item === 'object') {
      const obj = item as Record<string, unknown>;
      if (typeof obj.text === 'string') return obj.text;
    }
    return '';
  }
}

class EndpointTidakAda extends Error {}
