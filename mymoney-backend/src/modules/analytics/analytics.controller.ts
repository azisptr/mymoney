import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { AnalyticsService } from './analytics.service';
import { CashflowQueryDto } from './dto/cashflow-query.dto';

@Controller('analytics')
@UseGuards(JwtAuthGuard)
export class AnalyticsController {
  constructor(private readonly analytics: AnalyticsService) {}

  @Get('dashboard')
  dashboard(@CurrentUser('userId') userId: string) {
    return this.analytics.dashboard(userId);
  }

  @Get('cashflow')
  cashflow(@CurrentUser('userId') userId: string, @Query() query: CashflowQueryDto) {
    return this.analytics.cashflow(userId, query);
  }
}
