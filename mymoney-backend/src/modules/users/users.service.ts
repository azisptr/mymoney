import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';
import { UpdateUserDto } from './dto/update-user.dto';

const USER_SELECT = {
  id: true,
  fullName: true,
  email: true,
  paydayDate: true,
  currencyCode: true,
  subscriptionTier: true,
  fcmToken: true,
  createdAt: true,
  updatedAt: true,
} as const;

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService) {}

  async getMe(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: USER_SELECT,
    });
    if (!user) throw new NotFoundException('Pengguna tidak ditemukan');
    return user;
  }

  async updateMe(userId: string, dto: UpdateUserDto) {
    await this.getMe(userId);
    return this.prisma.user.update({
      where: { id: userId },
      data: {
        fullName: dto.fullName?.trim(),
        paydayDate: dto.paydayDate,
        currencyCode: dto.currencyCode?.toUpperCase(),
        fcmToken: dto.fcmToken,
      },
      select: USER_SELECT,
    });
  }
}
