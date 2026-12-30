FROM node:24-alpine

ENV NODE_ENV=production \
    PORT=3000 \
    DB_PATH=/app/data/recipes.db

WORKDIR /app

# Install production dependencies only using the lockfile for reproducible builds.
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# Copy application source and OpenAPI specification.
COPY docs/ ./docs/
COPY src/ ./src/

# Prepare writable SQLite data directory owned by the non-root node user.
RUN mkdir -p /app/data && chown -R node:node /app

USER node

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || 3000) + '/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "src/server.js"]
