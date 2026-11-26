import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { DebtsService } from './debts.service';
import {
  CreateDebtDto,
  CreateDebtPaymentDto,
  ListDebtsQueryDto,
  UpdateDebtDto,
} from './dto/debt.dto';

@Controller('debts')
@UseGuards(JwtAuthGuard)
export class DebtsController {
  constructor(private readonly debts: DebtsService) {}

  @Get()
  list(@CurrentUser('userId') userId: string, @Query() query: ListDebtsQueryDto) {
    return this.debts.list(userId, query);
  }

  @Post()
  create(@CurrentUser('userId') userId: string, @Body() dto: CreateDebtDto) {
    return this.debts.create(userId, dto);
  }

  @Get(':id')
  findOne(@CurrentUser('userId') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.debts.findOne(userId, id);
  }

  @Patch(':id')
  update(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateDebtDto,
  ) {
    return this.debts.update(userId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUser('userId') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.debts.remove(userId, id);
  }

  @Post(':id/payments')
  addPayment(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateDebtPaymentDto,
  ) {
    return this.debts.addPayment(userId, id, dto);
  }
}
