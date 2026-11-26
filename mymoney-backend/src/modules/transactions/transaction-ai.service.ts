import { BadRequestException, Injectable } from '@nestjs/common';
import { Type } from '@google/genai';
import { PrismaService } from '../../database/prisma.service';
import { toLocal } from '../../common/utils/period.util';
import { GeminiService } from '../ai/gemini.service';
import { ParsedTransactionResult } from './dto/transaction.dto';

interface RawParsed {
  type?: string;
  amount?: number;
  suggestedCategoryId?: string | null;
  suggestedWalletId?: string | null;
  merchantOrNote?: string;
  transactionDate?: string | null;
}

const PARSE_SCHEMA = {
  type: Type.OBJECT,
  properties: {
    type: { type: Type.STRING, enum: ['INCOME', 'EXPENSE'] },
    amount: { type: Type.NUMBER, description: 'Nominal dalam Rupiah penuh, tanpa desimal pecahan' },
    suggestedCategoryId: { type: Type.STRING, nullable: true },
    suggestedWalletId: { type: Type.STRING, nullable: true },
    merchantOrNote: { type: Type.STRING },
    transactionDate: { type: Type.STRING, nullable: true, description: 'Format YYYY-MM-DD' },
  },
  required: ['type', 'amount', 'merchantOrNote'],
  propertyOrdering: [
    'type',
    'amount',
    'suggestedCategoryId',
    'suggestedWalletId',
    'merchantOrNote',
    'transactionDate',
  ],
};

const SYSTEM_INSTRUCTION = [
  'Kamu adalah mesin ekstraksi transaksi keuangan pribadi berbahasa Indonesia.',
  'Keluarkan HANYA JSON sesuai skema.',
  'Aturan nominal: "32rb"/"32k" = 32000, "1,5jt"/"1.5 juta" = 1500000, "Rp 25.000" = 25000. Titik pada format Indonesia adalah pemisah ribuan.',
  'type: EXPENSE untuk belanja/pembayaran/pengeluaran, INCOME untuk gaji/bonus/pemasukan/diterima.',
  'suggestedCategoryId dan suggestedWalletId HARUS salah satu id dari daftar yang diberikan, atau null jika tidak yakin. Jangan membuat id baru.',
  'Kategori harus bertipe sama dengan type transaksi.',
  'merchantOrNote: nama merchant atau catatan singkat (maks 80 karakter), tanpa nominal.',
  'transactionDate: format YYYY-MM-DD. Hitung kata relatif ("kemarin", "tadi pagi", "2 hari lalu") dari tanggal hari ini yang diberikan. Jika tidak disebut, gunakan tanggal hari ini.',
].join('\n');

@Injectable()
export class TransactionAiService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly gemini: GeminiService,
  ) {}

  async parseText(userId: string, text: string): Promise<ParsedTransactionResult> {
    const context = await this.buildContext(userId);
    const prompt = `${context.promptHeader}\n\nTeks pengguna:\n"""${text.trim()}"""`;
    const raw = await this.gemini.generateJson<RawParsed>({
      systemInstruction: SYSTEM_INSTRUCTION,
      prompt,
      schema: PARSE_SCHEMA,
    });
    return this.normalize(raw, context);
  }

  async parseReceipt(
    userId: string,
    image: { mimeType: string; buffer: Buffer },
  ): Promise<ParsedTransactionResult> {
    const context = await this.buildContext(userId);
    const prompt = [
      context.promptHeader,
      '',
      'Gambar terlampir adalah foto struk belanja.',
      'Ambil TOTAL AKHIR yang dibayar (setelah diskon, pajak, dan biaya layanan), bukan subtotal atau uang tunai/kembalian.',
      'merchantOrNote = nama toko/merchant. type hampir selalu EXPENSE.',
      'Jika struk menyebut metode bayar yang cocok dengan salah satu dompet (mis. GoPay, BCA, Tunai), pilih dompet itu.',
    ].join('\n');
    const raw = await this.gemini.generateJson<RawParsed>({
      systemInstruction: SYSTEM_INSTRUCTION,
      prompt,
      schema: PARSE_SCHEMA,
      image: { mimeType: image.mimeType, base64: image.buffer.toString('base64') },
    });
    return this.normalize(raw, context);
  }

  private async buildContext(userId: string) {
    const [wallets, categories] = await Promise.all([
      this.prisma.wallet.findMany({
        where: { userId },
        select: { id: true, name: true, type: true },
        orderBy: { createdAt: 'asc' },
      }),
      this.prisma.category.findMany({
        where: { OR: [{ userId: null }, { userId }] },
        select: { id: true, name: true, type: true },
        orderBy: { name: 'asc' },
      }),
    ]);

    const today = toLocal(new Date()).toISOString().slice(0, 10);
    const promptHeader = [
      `Tanggal hari ini: ${today}`,
      `Dompet pengguna (id | nama | tipe):\n${wallets.map((w) => `${w.id} | ${w.name} | ${w.type}`).join('\n')}`,
      `Kategori (id | nama | tipe):\n${categories.map((c) => `${c.id} | ${c.name} | ${c.type}`).join('\n')}`,
    ].join('\n\n');

    return {
      promptHeader,
      today,
      walletIds: new Set(wallets.map((w) => w.id)),
      categoryTypeById: new Map(categories.map((c) => [c.id, c.type as string])),
    };
  }

  private normalize(
    raw: RawParsed,
    context: {
      today: string;
      walletIds: Set<string>;
      categoryTypeById: Map<string, string>;
    },
  ): ParsedTransactionResult {
    const amount = Number(raw.amount);
    if (!Number.isFinite(amount) || amount <= 0) {
      throw new BadRequestException(
        'Nominal transaksi tidak berhasil dikenali. Coba tulis nominalnya lebih jelas.',
      );
    }
    const type = raw.type === 'INCOME' ? 'INCOME' : 'EXPENSE';

    // Validasi id dari AI: tolak id yang bukan milik pengguna atau tipe kategori tidak cocok.
    const categoryId =
      raw.suggestedCategoryId && context.categoryTypeById.get(raw.suggestedCategoryId) === type
        ? raw.suggestedCategoryId
        : null;
    const walletId =
      raw.suggestedWalletId && context.walletIds.has(raw.suggestedWalletId)
        ? raw.suggestedWalletId
        : null;

    const dateText =
      raw.transactionDate && /^\d{4}-\d{2}-\d{2}$/.test(raw.transactionDate)
        ? raw.transactionDate
        : context.today;
    // Simpan sebagai tengah hari lokal agar aman dari pergeseran zona waktu.
    const transactionDate = new Date(`${dateText}T12:00:00.000Z`);
    const finalDate = Number.isNaN(transactionDate.getTime())
      ? new Date(`${context.today}T12:00:00.000Z`)
      : transactionDate;

    return {
      type,
      amount: Math.round(amount * 100) / 100,
      suggestedCategoryId: categoryId,
      suggestedWalletId: walletId,
      merchantOrNote: (raw.merchantOrNote ?? '').trim().slice(0, 120),
      transactionDate: finalDate.toISOString(),
    };
  }
}
