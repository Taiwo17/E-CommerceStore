
# ==========================================
# Stage 1: Build Dependencies
# ==========================================

FROM node:22-alpine AS builder

WORKDIR /app

COPY package.json package-lock.json ./

RUN npm ci

COPY . .


# ==========================================
# Stage 2: Production Dependencies
# ==========================================

FROM node:22-alpine AS production-deps

WORKDIR /app

ENV NODE_ENV=production

COPY package.json package-lock.json ./

RUN npm ci --omit=dev \
    && npm cache clean --force


# ==========================================
# Stage 3: Production Runtime
# ==========================================

FROM node:22-alpine AS production

ENV NODE_ENV=production

WORKDIR /app

# Copy production dependencies
COPY --from=production-deps --chown=node:node \
    /app/node_modules ./node_modules

# Copy package metadata
COPY --from=production-deps --chown=node:node \
    /app/package.json ./package.json

# Copy application source
COPY --from=builder --chown=node:node \
    /app/server.js ./server.js

COPY --from=builder --chown=node:node \
    /app/models ./models

COPY --from=builder --chown=node:node \
    /app/routes ./routes

COPY --from=builder --chown=node:node \
    /app/middleware ./middleware

# Run as non-root user
USER node

# Application port
EXPOSE 3001

# Health check
HEALTHCHECK --interval=30s --timeout=5s \
    --start-period=15s --retries=3 \
    CMD node -e "require('http').get('http://127.0.0.1:3001/health', (r) => process.exit(r.statusCode === 200 ? 0 : 1)).on('error', () => process.exit(1))"

# Start application
CMD ["node", "server.js"]
