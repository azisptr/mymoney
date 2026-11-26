import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';
import { CreateCategoryDto, UpdateCategoryDto } from './dto/category.dto';

@Injectable()
export class CategoriesService {
  constructor(private readonly prisma: PrismaService) {}

  /** Kategori sistem (userId null) digabung dengan kategori kustom milik pengguna. */
  list(userId: string, type?: 'INCOME' | 'EXPENSE') {
    return this.prisma.category.findMany({
      where: {
        OR: [{ userId: null }, { userId }],
        ...(type ? { type } : {}),
      },
      orderBy: [{ type: 'asc' }, { userId: { sort: 'asc', nulls: 'first' } }, { name: 'asc' }],
    });
  }

  create(userId: string, dto: CreateCategoryDto) {
    return this.prisma.category.create({
      data: {
        userId,
        name: dto.name.trim(),
        type: dto.type,
        icon: dto.icon,
        colorHex: dto.colorHex ?? '#64748B',
      },
    });
  }

  private async findCustom(userId: string, id: string) {
    const category = await this.prisma.category.findUnique({ where: { id } });
    if (!category) throw new NotFoundException('Kategori tidak ditemukan');
    if (category.userId === null) {
      throw new ForbiddenException('Kategori bawaan sistem tidak dapat diubah atau dihapus');
    }
    if (category.userId !== userId) {
      throw new NotFoundException('Kategori tidak ditemukan');
    }
    return category;
  }

  async update(userId: string, id: string, dto: UpdateCategoryDto) {
    await this.findCustom(userId, id);
    return this.prisma.category.update({
      where: { id },
      data: { name: dto.name?.trim(), icon: dto.icon, colorHex: dto.colorHex },
    });
  }

  async remove(userId: string, id: string) {
    await this.findCustom(userId, id);
    await this.prisma.category.delete({ where: { id } });
    return { id, deleted: true };
  }
}
