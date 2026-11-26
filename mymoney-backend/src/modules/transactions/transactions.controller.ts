import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { memoryStorage } from 'multer';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import {
  AiParseDto,
  CreateTransactionDto,
  ListTransactionsQueryDto,
  UpdateTransactionDto,
} from './dto/transaction.dto';
import {
  ALLOWED_RECEIPT_MIME,
  MAX_RECEIPT_BYTES,
  ReceiptStorageService,
  sniffImageMime,
} from './receipt-storage.service';
import { TransactionAiService } from './transaction-ai.service';
import { TransactionsService } from './transactions.service';

@Controller('transactions')
@UseGuards(JwtAuthGuard)
export class TransactionsController {
  constructor(
    private readonly transactions: TransactionsService,
    private readonly ai: TransactionAiService,
    private readonly receipts: ReceiptStorageService,
  ) {}

  @Get()
  list(@CurrentUser('userId') userId: string, @Query() query: ListTransactionsQueryDto) {
    return this.transactions.list(userId, query);
  }

  @Post()
  create(@CurrentUser('userId') userId: string, @Body() dto: CreateTransactionDto) {
    return this.transactions.create(userId, dto);
  }

  // Rute statis harus dideklarasikan sebelum rute ":id".
  @Post('ai-parse')
  @HttpCode(HttpStatus.OK)
  aiParse(@CurrentUser('userId') userId: string, @Body() dto: AiParseDto) {
    return this.ai.parseText(userId, dto.text);
  }

  @Post('scan-receipt')
  @HttpCode(HttpStatus.OK)
  @UseInterceptors(
    FileInterceptor('receipt', {
      storage: memoryStorage(),
      limits: { fileSize: MAX_RECEIPT_BYTES, files: 1 },
      fileFilter: (_req, file, cb) => {
        const declared = file.mimetype;
        if (!ALLOWED_RECEIPT_MIME.includes(declared) && declared !== 'application/octet-stream') {
          cb(new BadRequestException('Format gambar harus JPEG, PNG, WEBP, atau HEIC'), false);
          return;
        }
        cb(null, true);
      },
    }),
  )
  async scanReceipt(
    @CurrentUser('userId') userId: string,
    @UploadedFile() file: Express.Multer.File | undefined,
  ) {
    if (!file) {
      throw new BadRequestException('File struk wajib diunggah pada field "receipt"');
    }
    const mimeType = sniffImageMime(file.buffer);
    if (!mimeType) {
      throw new BadRequestException('File bukan gambar yang valid (JPEG, PNG, WEBP, atau HEIC)');
    }
    const parsed = await this.ai.parseReceipt(userId, { mimeType, buffer: file.buffer });
    // Simpan setelah AI berhasil agar tidak ada file yatim bila ekstraksi gagal.
    const attachmentUrl = await this.receipts.save(file.buffer, mimeType);
    return { ...parsed, attachmentUrl };
  }

  @Get(':id')
  findOne(@CurrentUser('userId') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.transactions.findOne(userId, id);
  }

  @Patch(':id')
  update(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateTransactionDto,
  ) {
    return this.transactions.update(userId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUser('userId') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.transactions.remove(userId, id);
  }
}
