import { Module } from '@nestjs/common';
import { ReceiptStorageService } from './receipt-storage.service';
import { TransactionAiService } from './transaction-ai.service';
import { TransactionsController } from './transactions.controller';
import { TransactionsService } from './transactions.service';

@Module({
  controllers: [TransactionsController],
  providers: [TransactionsService, TransactionAiService, ReceiptStorageService],
  exports: [TransactionsService, ReceiptStorageService],
})
export class TransactionsModule {}
