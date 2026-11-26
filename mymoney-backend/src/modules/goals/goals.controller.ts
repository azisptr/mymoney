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
  Query,
  UseGuards,
} from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import {
  AllocateGoalDto,
  CreateGoalDto,
  DeleteGoalQueryDto,
  UpdateGoalDto,
} from './dto/goal.dto';
import { GoalsService } from './goals.service';

@Controller('saving-goals')
@UseGuards(JwtAuthGuard)
export class GoalsController {
  constructor(private readonly goals: GoalsService) {}

  @Get()
  list(@CurrentUser('userId') userId: string) {
    return this.goals.list(userId);
  }

  @Post()
  create(@CurrentUser('userId') userId: string, @Body() dto: CreateGoalDto) {
    return this.goals.create(userId, dto);
  }

  @Patch(':id')
  update(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateGoalDto,
  ) {
    return this.goals.update(userId, id, dto);
  }

  @Post(':id/allocate')
  @HttpCode(HttpStatus.OK)
  allocate(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AllocateGoalDto,
  ) {
    return this.goals.allocate(userId, id, dto);
  }

  @Delete(':id')
  remove(
    @CurrentUser('userId') userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Query() query: DeleteGoalQueryDto,
  ) {
    return this.goals.remove(userId, id, query.refundWalletId);
  }
}
