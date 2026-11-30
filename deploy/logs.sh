#!/usr/bin/env bash
# Follow the frontend logs on the VPS:  bash /opt/kibiraweb/src/deploy/logs.sh
exec docker compose -f /opt/kibiraweb/src/deploy/docker-compose.yml logs -f --tail 200 app
