#!/usr/bin/env bash
# Runs on the VPS as "deploy" (GitHub Actions calls it after syncing the code).
# Builds the new image, restarts the app, waits for the health check, and rolls back
# to the previous image if the new one never becomes healthy.
set -euo pipefail

cd /opt/kibiraweb/src
DC=(docker compose -f deploy/docker-compose.yml)

if [ ! -s /opt/kibiraweb/.env ]; then
  echo "/opt/kibiraweb/.env is empty - add the app's environment variables first (deploy/README.md)." >&2
  exit 1
fi

# Keep the current image so we can roll back.
docker image inspect kibira-web:latest >/dev/null 2>&1 && docker tag kibira-web:latest kibira-web:previous

# Downloads from GitHub (npm packages) sometimes time out
# during npm ci, so retry the build a couple of times before giving up.
for attempt in 1 2 3; do
  echo "==> Building (attempt $attempt)"
  "${DC[@]}" build --build-arg ENV_HASH="$(sha256sum /opt/kibiraweb/.env | cut -c1-16)" app && break
  [ "$attempt" = 3 ] && { echo "!! Build failed 3 times" >&2; exit 1; }
  sleep 15
done

echo "==> Starting"
"${DC[@]}" up -d --remove-orphans

wait_healthy() {
  local id status
  id="$("${DC[@]}" ps -q app)"
  for _ in $(seq 1 60); do # up to 5 minutes
    status="$(docker inspect -f '{{.State.Health.Status}}' "$id" 2>/dev/null || echo starting)"
    [ "$status" = healthy ] && return 0
    [ "$status" = unhealthy ] && return 1
    sleep 5
  done
  return 1
}

if wait_healthy; then
  echo "==> Healthy"
  docker image prune -f >/dev/null
  exit 0
fi

echo "!! New version is not healthy. Last logs:" >&2
"${DC[@]}" logs --tail 150 app >&2 || true

if docker image inspect kibira-web:previous >/dev/null 2>&1; then
  echo "==> Rolling back to the previous image" >&2
  docker tag kibira-web:previous kibira-web:latest
  "${DC[@]}" up -d --no-build app
fi
exit 1
