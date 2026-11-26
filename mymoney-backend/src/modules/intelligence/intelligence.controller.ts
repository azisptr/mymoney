import {
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { InsightQueryDto } from './dto/insight.dto';
import { IntelligenceService } from './intelligence.service';

@Controller('intelligence')
@UseGuards(JwtAuthGuard)
export class IntelligenceController {
  constructor(private readonly intelligence: IntelligenceService) {}

  @Get('insights')
  get(@CurrentUser('userId') userId: string, @Query() query: InsightQueryDto) {
    return this.intelligence.getInsight(userId, query);
  }

  // Kedua path diterima: /insights (kontrak PRD) dan /insights/generate (spesifikasi build).
  @Post(['insights', 'insights/generate'])
  @HttpCode(HttpStatus.OK)
  generate(@CurrentUser('userId') userId: string, @Query() query: InsightQueryDto) {
    return this.intelligence.generate(userId, query);
  }
}
