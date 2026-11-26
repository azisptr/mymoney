import {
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
  UseGuards,
} from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import {
  CreateRecurringBillDto,
  PayRecurringBillDto,
  UpdateRecurringBillDto,
} from './dto/recurring-bill.dto';
import { RecurringBillsService } from './recurring-bills.service';

@Controller('recurring-bills')
@UseGuards(JwtAuthGuard)
export class RecurringBillsController {
  constructor(private readonly bills: RecurringBillsService) {}

  @Get()
  list(@CurrentUser('userId') userId: string) {
    return this.bills.list(userId);
  }

  @Post()
  create(@CurrentUser('userId') userId: string, @Body() dto: CreateRecurringBillDto) {
    return this.bills.create(userId, dto);
  }

  @Patch(':id')
  update(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateRecurringBillDto,
  ) {
    return this.bills.update(userId, id, dto);
  }

  @Post(':id/pay')
  @HttpCode(HttpStatus.OK)
  pay(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: PayRecurringBillDto,
  ) {
    return this.bills.markPaid(userId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUser('userId') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.bills.remove(userId, id);
  }
}
