# MYMONEY Backend

NestJS 11 + Prisma 6 + PostgreSQL 16. Semua endpoint di bawah prefix `/api/v1`.

## Menjalankan

```bash
cp .env.example .env        # isi JWT_*_SECRET dan GEMINI_API_KEY
docker compose up -d db     # PostgreSQL saja
npm install
npx prisma generate
npx prisma migrate deploy   # atau: npx prisma migrate dev
npx prisma db seed          # 14 kategori default (idempoten)
npm run start:dev
```

Seluruh stack (db + api): `docker compose up --build`.

Cek build: `npm run build` (wajib setelah `npx prisma generate`).

## Modul & endpoint utama

| Modul | Endpoint |
|---|---|
| Auth | `POST /auth/register`, `/auth/login`, `/auth/refresh`, `GET /auth/me` |
| Users | `GET/PATCH /users/me` |
| Wallets | `GET/POST /wallets`, `PATCH/DELETE /wallets/:id` |
| Categories | `GET/POST /categories`, `PATCH/DELETE /categories/:id` |
| Transactions | `GET/POST /transactions`, `PATCH/DELETE /transactions/:id`, `POST /transactions/ai-parse`, `POST /transactions/scan-receipt` |
| Budgets | `GET /budgets/progress`, `PUT /budgets` |
| Saving goals | `GET/POST /saving-goals`, `POST /saving-goals/:id/allocate`, `DELETE /saving-goals/:id?refundWalletId=` |
| Recurring bills | `GET/POST /recurring-bills`, `POST /recurring-bills/:id/pay`, `DELETE` |
| Debts | `GET/POST /debts`, `POST /debts/:id/payments`, `DELETE /debts/:id` |
| Analytics | `GET /analytics/dashboard`, `/analytics/cashflow` |
| Intelligence | `GET /intelligence/insights`, `POST /intelligence/insights/generate` |

## Catatan desain

- Saldo dompet diubah hanya di dalam `prisma.$transaction` (ACID); edit transaksi = revert efek lama + terapkan efek baru.
- Nominal memakai `Decimal(15,2)`; zona waktu siklus gajian `Asia/Jakarta`.
- Gemini hanya menerima data agregat (bukan transaksi mentah); hasil insight di-cache di tabel `ai_insights`.
- Struk disimpan di `UPLOAD_DIR/receipts` (nama UUID) dan disajikan di `/uploads`.
- Refresh token stateless (tanpa daftar cabut).
