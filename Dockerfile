# =============================================================================
# OpenCode Web - Production Dockerfile
# =============================================================================
# Multi-stage build optimized for Coolify deployment
# Based on Bun runtime with Alpine Linux for minimal image size
# =============================================================================

# -----------------------------------------------------------------------------
# Stage 1: Dependencies
# -----------------------------------------------------------------------------
FROM oven/bun:1.3.0-alpine AS deps

WORKDIR /app

# Copy package files for dependency installation
COPY opencode-web/package.json opencode-web/bun.lock ./
COPY opencode-web/bunfig.toml ./

# Install dependencies with frozen lockfile for reproducibility
RUN bun install --frozen-lockfile --production=false

# -----------------------------------------------------------------------------
# Stage 2: Builder
# -----------------------------------------------------------------------------
FROM oven/bun:1.3.0-alpine AS builder

WORKDIR /app

# Copy dependencies from deps stage
COPY --from=deps /app/node_modules ./node_modules

# Copy source code
COPY opencode-web/ ./

# Set production environment
ENV NODE_ENV=production
ENV OPENCODE_CHANNEL=latest

# Build the application
# This creates dist/client (static assets) and dist/server (SSR handler)
RUN bun run build

# -----------------------------------------------------------------------------
# Stage 3: Production Runtime
# -----------------------------------------------------------------------------
FROM oven/bun:1.3.0-alpine AS runtime

# Install curl for health checks
RUN apk add --no-cache curl

WORKDIR /app

# Copy production dependencies only
COPY --from=deps /app/node_modules ./node_modules

# Copy built application from builder stage
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/server.ts ./
COPY --from=builder /app/package.json ./
COPY --from=builder /app/src/lib/opencode-config.js ./src/lib/

# Set production environment variables
ENV NODE_ENV=production
ENV OPENCODE_WEB_HOST=0.0.0.0
ENV OPENCODE_WEB_PORT=3000

# Expose application port
EXPOSE 3000

# Use non-root user for security
USER bun

# Health check for Coolify
# Checks if the server responds on the health endpoint
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
  CMD curl -f http://localhost:3000/ || exit 1

# Start the production server
CMD ["bun", "server.ts"]
