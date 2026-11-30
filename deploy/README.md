# Deploying Ekibira-AI (www.kibiraai.com) to the Contabo VPS

The Kibira AI website (Next.js) runs on the same server as its API, the Tuogere
backend (`45.13.235.212`):

- **Code:** `/opt/kibiraweb/src`, synced by GitHub Actions on every push to `main`
- **Environment:** `/opt/kibiraweb/.env`
  - `NEXT_PUBLIC_STRAPI_URL=https://tuogere.ara44.com` (baked in at build time; the
    Content Security Policy only allows API calls to this origin)
  - `OPENAI_API_KEY` (server-side, used by the `/api/*` routes)
  - Optional: `EWS_FORECAST_URL` (external forecast feed; without it the built-in
    sources are used) and `NEXT_PUBLIC_KIBIRA_ADMIN_EMAILS` (unset in production).

  Variables are passed to `next build` as a BuildKit secret, never stored in the
  image. After changing a `NEXT_PUBLIC_*` value, redeploy.
- **HTTPS:** handled by the shared Caddy in `/opt/edge`; the site file is
  `/opt/edge/sites/kibiraweb.caddy`. `kibiraai.com` redirects to `www.kibiraai.com`.
- **Health check:** `/robots.txt`. A deploy that never becomes healthy rolls back to
  the previous image.

## Everyday commands (on the server, as `deploy`)

```bash
bash /opt/kibiraweb/src/deploy/logs.sh            # app logs
bash /opt/kibiraweb/src/deploy/remote-deploy.sh   # rebuild and restart by hand
```
