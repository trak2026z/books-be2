# --- build stage ---
FROM node:20-alpine AS builder
WORKDIR /app
RUN apk add --no-cache openssl libc6-compat

COPY package*.json ./
# jeśli brak package-lock.json -> zamień na RUN npm install
RUN npm ci

COPY tsconfig*.json nest-cli.json ./
COPY prisma ./prisma
COPY src ./src

# ENV potrzebne do prisma generate podczas builda
ARG DATABASE_URL="postgresql://postgres:postgres@db:5432/booksdb"
ENV DATABASE_URL=${DATABASE_URL}

RUN npx prisma generate
RUN npm run build
RUN test -f dist/main.js || (echo 'dist/main.js not found' && ls -R && exit 1)

# --- runtime stage ---
FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
RUN apk add --no-cache openssl libc6-compat

COPY package*.json ./
RUN npm ci --omit=dev               # prisma jest w dependencies, więc będzie zainstalowana

COPY --from=builder /app/dist ./dist
COPY --from=builder /app/prisma ./prisma

# start: generate + migrate + start
CMD ["sh", "-c", "npm run docker:start"]
