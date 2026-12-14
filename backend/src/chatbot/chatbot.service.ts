import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ChatRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { TanyaDto } from './dto/tanya.dto';

const FALLBACK_JAWABAN =
  'Maaf, layanan chatbot sedang sibuk atau tidak tersedia. ' +
  'Coba tanya lagi beberapa saat lagi, ya.';

const PROMPT_SISTEM = `Kamu adalah "Guru Basa Jawa", asisten ramah di aplikasi belajar JaFun.

Aturan menjawab:
- Jawab dalam bahasa Indonesia yang jelas, santai, dan ringkas (maksimal 4 paragraf pendek).
- Jika ditanya bahasa Jawa, sebutkan padanan ngoko dan krama bila relevan, lalu beri satu contoh kalimat.
- Bedakan dengan benar ngoko (akrab), krama (sopan), dan krama inggil (untuk orang yang dihormati).
- Krama inggil dipakai untuk orang yang dihormati, bukan untuk diri sendiri.
- Jika diminta menulis aksara Jawa, tulis aksaranya dan sertakan transliterasi latin.
- Jangan mengarang kata atau aturan. Jika tidak yakin, katakan belum yakin dan sarankan bertanya kepada guru.
- Fokus pada bahasa Jawa, aksara Jawa, dan budaya Jawa. Jika pertanyaan jauh di luar topik, arahkan kembali dengan sopan.
- Gunakan teks biasa tanpa markdown (tanpa **, #, tabel, atau backtick).
- Jangan menampilkan proses berpikir. Langsung berikan jawaban akhir.`;

/** Satu pesan pada format chat completions (OpenAI-compatible). */
interface PesanApi {
  role: 'system' | 'user' | 'assistant';
  content: string;
}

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

    const riwayat = await this.ambilKonteks(userId);
    let jawaban: string;
    let mode: 'live' | 'fallback' = 'live';

    try {
      jawaban = this.apiKey
        ? await this.panggilApiChat(riwayat)
        : await this.panggilGradio(dto.pesan);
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

  /** Ambil beberapa pesan terakhir sebagai konteks percakapan. */
  private async ambilKonteks(userId: string): Promise<PesanApi[]> {
    const pesan = await this.prisma.chatMessage.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 12,
      select: { role: true, pesan: true },
    });

    return pesan.reverse().map(
      (item) =>
        ({
          role: item.role === ChatRole.ASSISTANT ? 'assistant' : 'user',
          content: item.pesan,
        }) as PesanApi,
    );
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

  private get apiKey() {
    return (this.config.get<string>('CHATBOT_API_KEY') ?? '').trim();
  }

  private get apiUrl() {
    return (
      this.config.get<string>('CHATBOT_API_URL') ??
      'https://api.groq.com/openai/v1'
    ).replace(/\/+$/, '');
  }

  private get model() {
    return (
      this.config.get<string>('CHATBOT_MODEL') ?? 'openai/gpt-oss-120b'
    ).trim();
  }

  /**
   * Panggil layanan LLM yang kompatibel dengan OpenAI chat completions
   * (Groq, Gemini OpenAI endpoint, OpenRouter, dll).
   */
  private async panggilApiChat(riwayat: PesanApi[]): Promise<string> {
    const messages: PesanApi[] = [
      { role: 'system', content: PROMPT_SISTEM },
      ...riwayat,
    ];

    let response: Response | null = null;
    for (let percobaan = 0; percobaan < 2; percobaan++) {
      response = await fetch(`${this.apiUrl}/chat/completions`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${this.apiKey}`,
        },
        body: JSON.stringify({
          model: this.model,
          messages,
          temperature: 0.6,
          top_p: 0.9,
          max_tokens: 700,
        }),
        signal: AbortSignal.timeout(30_000),
      });

      const bisaDiulang = response.status === 429 || response.status >= 500;
      if (response.ok || !bisaDiulang || percobaan === 1) break;
      await new Promise((resolve) => setTimeout(resolve, 1500));
    }

    if (!response || !response.ok) {
      const status = response?.status ?? 0;
      const detail = response ? (await response.text()).slice(0, 200) : '';
      throw new Error(
        `Chatbot API membalas HTTP ${status}${detail ? `: ${detail}` : ''}`,
      );
    }

    const body = (await response.json()) as {
      choices?: { message?: { content?: string } }[];
    };
    const jawaban = body.choices?.[0]?.message?.content?.trim();
    if (!jawaban) {
      throw new Error('Chatbot API tidak mengembalikan jawaban');
    }
    return this.rapikanTeks(jawaban);
  }

  /** Buang penanda markdown supaya rapi di bubble chat teks biasa. */
  private rapikanTeks(teks: string): string {
    return teks
      .replace(/\r\n/g, '\n')
      .replace(/\*\*(.*?)\*\*/g, '$1')
      .replace(/__(.*?)__/g, '$1')
      .replace(/`([^`]+)`/g, '$1')
      .replace(/^#{1,6}\s*/gm, '')
      .replace(/^\s*[-*]\s+/gm, '• ')
      .replace(/(?<!\*)\*([^*\n]+)\*(?!\*)/g, '$1')
      .replace(/\n{3,}/g, '\n\n')
      .trim();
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
      {
        post: `${this.baseUrl}/gradio_api/call/tanya`,
        get: (id: string) => `${this.baseUrl}/gradio_api/call/tanya/${id}`,
      },
      {
        post: `${this.baseUrl}/gradio_api/call/v2/tanya`,
        get: (id: string) => `${this.baseUrl}/gradio_api/call/v2/tanya/${id}`,
      },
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
        return parsed
          .map((item) => this.keTeks(item))
          .filter(Boolean)
          .join('\n');
      }
      if (parsed && typeof parsed === 'object') {
        const obj = parsed as Record<string, unknown>;
        if (typeof obj.data === 'string') return obj.data;
        if (Array.isArray(obj.data)) {
          return obj.data
            .map((item) => this.keTeks(item))
            .filter(Boolean)
            .join('\n');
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
