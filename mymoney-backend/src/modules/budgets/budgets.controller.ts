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
import { BudgetsService } from './budgets.service';
import { BudgetQueryDto, UpdateBudgetDto, UpsertBudgetDto } from './dto/budget.dto';

@Controller('budgets')
@UseGuards(JwtAuthGuard)
export class BudgetsController {
  constructor(private readonly budgets: BudgetsService) {}

  @Get()
  progress(@CurrentUser('userId') userId: string, @Query() query: BudgetQueryDto) {
    return this.budgets.getProgress(userId, query);
  }

  @Post()
  upsert(@CurrentUser('userId') userId: string, @Body() dto: UpsertBudgetDto) {
    return this.budgets.upsert(userId, dto);
  }

  @Patch(':id')
  update(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateBudgetDto,
  ) {
    return this.budgets.update(userId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUser('userId') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.budgets.remove(userId, id);
  }
}
