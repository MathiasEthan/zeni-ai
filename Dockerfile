# Stage 1: Install dependencies
FROM node:20-alpine AS deps
WORKDIR /app
RUN apk add --no-cache libc6-compat
COPY package.json package-lock.json* ./
RUN npm ci

# Stage 2: Build the application
FROM node:20-alpine AS builder
WORKDIR /app

# Copy package files and dependencies
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Accept build-time environment variables (Render passes env vars as build args)
ARG NEXT_PUBLIC_API_URL=https://zeni-ai-frontend.onrender.com
ARG NEXT_PUBLIC_BACKEND_URL=https://zeni-agent-backend.onrender.com
ARG USE_BACKEND=true

# Set environment variables for build
ENV NEXT_PUBLIC_API_URL=$NEXT_PUBLIC_API_URL
ENV NEXT_PUBLIC_BACKEND_URL=$NEXT_PUBLIC_BACKEND_URL
ENV USE_BACKEND=$USE_BACKEND
ENV NEXT_TELEMETRY_DISABLED=1

RUN npm run build

# Stage 3: Production image - final, small image
FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV HOSTNAME="0.0.0.0"
ENV PORT=10000

# Copy built application from builder stage
COPY --from=builder /app/public ./public
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static

# Accept runtime environment variables
ARG NEXT_PUBLIC_API_URL=https://zeni-ai-frontend.onrender.com
ARG NEXT_PUBLIC_BACKEND_URL=https://zeni-agent-backend.onrender.com
ARG USE_BACKEND=true

# Set runtime environment variables
ENV NEXT_PUBLIC_API_URL=$NEXT_PUBLIC_API_URL
ENV NEXT_PUBLIC_BACKEND_URL=$NEXT_PUBLIC_BACKEND_URL
ENV USE_BACKEND=$USE_BACKEND

# Render injects PORT at runtime (default 10000)
EXPOSE 10000

CMD ["node", "server.js"]
