import { PrismaClient, TransactionType } from '@prisma/client';

const prisma = new PrismaClient();

interface SeedCategory {
  name: string;
  type: TransactionType;
  icon: string;
  colorHex: string;
}

// 14 kategori default sistem (userId = null): 9 EXPENSE + 5 INCOME.
const DEFAULT_CATEGORIES: SeedCategory[] = [
  // EXPENSE (9)
  { name: 'Makanan & Minuman', type: 'EXPENSE', icon: 'restaurant', colorHex: '#F97316' },
  { name: 'Transportasi', type: 'EXPENSE', icon: 'directions_car', colorHex: '#3B82F6' },
  { name: 'Belanja', type: 'EXPENSE', icon: 'shopping_bag', colorHex: '#EC4899' },
  { name: 'Tagihan & Utilitas', type: 'EXPENSE', icon: 'receipt_long', colorHex: '#EAB308' },
  { name: 'Hiburan', type: 'EXPENSE', icon: 'movie', colorHex: '#A855F7' },
  { name: 'Kesehatan', type: 'EXPENSE', icon: 'favorite', colorHex: '#EF4444' },
  { name: 'Pendidikan', type: 'EXPENSE', icon: 'school', colorHex: '#06B6D4' },
  { name: 'Rumah & Tempat Tinggal', type: 'EXPENSE', icon: 'home', colorHex: '#84CC16' },
  { name: 'Lain-lain', type: 'EXPENSE', icon: 'more_horiz', colorHex: '#64748B' },
  // INCOME (5)
  { name: 'Gaji', type: 'INCOME', icon: 'payments', colorHex: '#10B981' },
  { name: 'Bonus', type: 'INCOME', icon: 'card_giftcard', colorHex: '#14B8A6' },
  { name: 'Freelance', type: 'INCOME', icon: 'work', colorHex: '#22C55E' },
  { name: 'Investasi', type: 'INCOME', icon: 'trending_up', colorHex: '#6366F1' },
  { name: 'Pemasukan Lain', type: 'INCOME', icon: 'add_circle', colorHex: '#38BDF8' },
];

async function main() {
  let created = 0;
  for (const category of DEFAULT_CATEGORIES) {
    // Idempotent: userId null tidak bisa dipakai di unique constraint, jadi cek manual.
    const existing = await prisma.category.findFirst({
      where: { userId: null, name: category.name, type: category.type },
    });
    if (existing) {
      await prisma.category.update({
        where: { id: existing.id },
        data: { icon: category.icon, colorHex: category.colorHex },
      });
      continue;
    }
    await prisma.category.create({ data: { ...category, userId: null } });
    created += 1;
  }
  console.log(
    `Seed selesai: ${created} kategori baru, total default ${DEFAULT_CATEGORIES.length}.`,
  );
}

main()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
