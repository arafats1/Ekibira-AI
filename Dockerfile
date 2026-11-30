# Kibira AI website (Next.js, www.kibiraai.com) production image.
#
# NEXT_PUBLIC_* values are baked into the browser bundle at build time, so the
# build reads the server's env file through a BuildKit secret mounted as
# .env.production.local for that one step. The secret is never written into an
# image layer; at runtime the same file is passed in by docker compose.
FROM node:22-bookworm-slim

WORKDIR /opt/app

COPY package.json package-lock.json ./
RUN npm ci

COPY . .

ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1
# Docker doesn't rebuild when only the secret file changes, so the deploy script
# passes a fingerprint of the env file: any change to it forces a fresh build.
ARG ENV_HASH
RUN --mount=type=secret,id=app_env,target=/opt/app/.env.production.local \
    npm run build

ENV PORT=3000 \
    HOSTNAME=0.0.0.0
EXPOSE 3000
CMD ["npm", "run", "start"]
