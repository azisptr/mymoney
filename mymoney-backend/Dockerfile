FROM node:22-bookworm-slim AS base
WORKDIR /app
RUN apt-get update -y && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*

FROM base AS deps
COPY package.json package-lock.json ./
RUN npm ci

FROM deps AS build
COPY tsconfig.json tsconfig.build.json nest-cli.json ./
COPY prisma ./prisma
COPY src ./src
RUN npx prisma generate && npm run build

FROM base AS runtime
ENV NODE_ENV=production
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY --from=build /app/prisma ./prisma
COPY package.json tsconfig.json ./
RUN mkdir -p /app/uploads
EXPOSE 3000
# Migrasi + seed kategori default (idempotent), lalu jalankan API.
ENV NODE_OPTIONS=--max-old-space-size=384
CMD ["sh", "-c", "npx prisma migrate deploy && TS_NODE_TRANSPILE_ONLY=true npx ts-node prisma/seed.ts && node dist/main.js"]