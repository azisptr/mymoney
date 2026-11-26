import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { randomUUID } from 'crypto';
import { mkdir, writeFile } from 'fs/promises';
import { join, resolve } from 'path';

const EXTENSION_BY_MIME: Record<string, string> = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
  'image/heic': 'heic',
  'image/heif': 'heif',
};

export const ALLOWED_RECEIPT_MIME = Object.keys(EXTENSION_BY_MIME);
export const MAX_RECEIPT_BYTES = 8 * 1024 * 1024;

/** Deteksi tipe gambar dari magic bytes (tidak bergantung pada Content-Type kiriman klien). */
export function sniffImageMime(buf: Buffer): string | null {
  if (buf.length < 12) return null;
  if (buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) return 'image/jpeg';
  if (buf.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) {
    return 'image/png';
  }
  if (buf.subarray(0, 4).toString('ascii') === 'RIFF' && buf.subarray(8, 12).toString('ascii') === 'WEBP') {
    return 'image/webp';
  }
  if (buf.subarray(4, 8).toString('ascii') === 'ftyp') {
    const brand = buf.subarray(8, 12).toString('ascii');
    if (['heic', 'heix', 'hevc', 'hevx'].includes(brand)) return 'image/heic';
    if (['mif1', 'msf1', 'heim', 'heis'].includes(brand)) return 'image/heif';
  }
  return null;
}

@Injectable()
export class ReceiptStorageService {
  constructor(private readonly config: ConfigService) {}

  uploadRoot(): string {
    return resolve(this.config.get<string>('UPLOAD_DIR') ?? 'uploads');
  }

  /** Simpan foto struk dan kembalikan path publik (disajikan statis di /uploads). */
  async save(buffer: Buffer, mimeType: string): Promise<string | null> {
  if (this.config.get<string>('STORE_RECEIPT_IMAGES') === 'false') return null;
  const ext = EXTENSION_BY_MIME[mimeType] ?? 'jpg';
  const fileName = `${randomUUID()}.${ext}`;
  const dir = join(this.uploadRoot(), 'receipts');
  await mkdir(dir, { recursive: true });
  await writeFile(join(dir, fileName), buffer);
  return `/uploads/receipts/${fileName}`;
  }
}
