# Stage 1: download the packages once, then build the API and the web pages
FROM node:22-alpine AS build
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
# Give slow or unstable internet connections more attempts.
ENV npm_config_fetch_retries=5
ENV npm_config_fetch_retry_maxtimeout=120000
COPY package.json package-lock.json ./
COPY backend/package.json backend/
COPY frontend/package.json frontend/
RUN npm ci --no-audit --no-fund
COPY . .
RUN npm run build
# Keep only what the running API needs, reusing the packages already downloaded.
RUN npm ci --omit=dev --workspace backend --offline --no-audit --no-fund

# Stage 2: only what is needed to run
FROM node:22-alpine
WORKDIR /app
# Listen on all interfaces inside the container. The published port decides who can reach it.
ENV HOST=0.0.0.0
COPY --from=build /app/node_modules node_modules
COPY --from=build /app/backend/package.json backend/
COPY --from=build /app/backend/dist/src backend/dist/src
COPY --from=build /app/frontend/out frontend/out
USER node
EXPOSE 3000
HEALTHCHECK --interval=10s --timeout=3s --start-period=20s \
  CMD node -e "fetch('http://127.0.0.1:3000/api/health').then(r => process.exit(r.ok ? 0 : 1), () => process.exit(1))"
CMD ["node", "backend/dist/src/main.js"]
