import { Injectable, Logger, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { GoogleGenAI, Schema } from '@google/genai';

export interface GeminiImagePart {
  mimeType: string;
  base64: string;
}

interface GenerateJsonOptions {
  systemInstruction: string;
  prompt: string;
  schema: Schema;
  image?: GeminiImagePart;
  temperature?: number;
}

/**
 * Pembungkus tipis Gemini API. Semua pemanggilan memakai Structured JSON Output
 * (responseMimeType application/json + responseSchema).
 */
@Injectable()
export class GeminiService {
  private readonly logger = new Logger(GeminiService.name);
  private client: GoogleGenAI | null = null;

  constructor(private readonly config: ConfigService) {}

  private get model(): string {
    return this.config.get<string>('GEMINI_MODEL') ?? 'gemini-2.5-flash';
  }

  private getClient(): GoogleGenAI {
    const apiKey = this.config.get<string>('GEMINI_API_KEY');
    if (!apiKey) {
      throw new ServiceUnavailableException(
        'Fitur AI belum dikonfigurasi di server (GEMINI_API_KEY kosong)',
      );
    }
    if (!this.client) {
      this.client = new GoogleGenAI({ apiKey });
    }
    return this.client;
  }

  async generateJson<T>(options: GenerateJsonOptions): Promise<T> {
    const client = this.getClient();

    const parts: Array<{ text: string } | { inlineData: { mimeType: string; data: string } }> = [];
    if (options.image) {
      parts.push({
        inlineData: { mimeType: options.image.mimeType, data: options.image.base64 },
      });
    }
    parts.push({ text: options.prompt });

    let text: string | undefined;
    try {
      const response = await client.models.generateContent({
        model: this.model,
        contents: [{ role: 'user', parts }],
        config: {
          systemInstruction: options.systemInstruction,
          responseMimeType: 'application/json',
          responseSchema: options.schema,
          temperature: options.temperature ?? 0.2,
          // Ekstraksi terstruktur tidak butuh "thinking": lebih cepat dan hemat token.
          thinkingConfig: { thinkingBudget: 0 },
        },
      });
      text = response.text;
    } catch (error) {
      this.logger.error(
        `Gemini request gagal: ${error instanceof Error ? error.message : String(error)}`,
      );
      throw new ServiceUnavailableException(
        'Layanan AI sedang tidak tersedia. Silakan coba lagi sesaat lagi.',
      );
    }

    if (!text) {
      throw new ServiceUnavailableException('AI tidak mengembalikan hasil. Silakan coba lagi.');
    }
    try {
      return JSON.parse(text) as T;
    } catch {
      this.logger.error(`Respons Gemini bukan JSON valid: ${text.slice(0, 200)}`);
      throw new ServiceUnavailableException('Format respons AI tidak valid. Silakan coba lagi.');
    }
  }
}
