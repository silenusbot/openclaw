# ericrank/openclaw

A custom Docker image that extends the official [OpenClaw](https://openclaw.ai) gateway with additional developer tools, configured for deployment on TrueNAS Scale.

**Added on top of the official image:**
- `gh` — GitHub CLI
- `ffmpeg` — audio/video processing
- `claude` — Claude Code CLI (`@anthropic-ai/claude-code`)
- `gemini` — Gemini CLI (`@google/gemini-cli`)
- Python 3 + pip + venv + build tools
- UID/GID remapped to `568` (TrueNAS Scale default app user)

The base image is `ghcr.io/openclaw/openclaw` — see `docker-bake.hcl` for the pinned version.

---

## Dependencies

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (or Docker Engine + Compose v2)
- A GitHub account (for pushing to ghcr.io)

---

## Build

Builds are defined in `docker-bake.hcl`. Update `OPENCLAW_VERSION` there (and the `ARG OPENCLAW_BASE` default in `Dockerfile`) when upgrading the base image.

```bash
# Build for linux/amd64 — produces :2026.x.x and :latest tags
docker buildx bake

# Build and push to ghcr.io
docker buildx bake --push
```

GitHub Actions builds and pushes automatically on every merge to `main`.

---

## First-time setup

```bash
# 1. Create your .env from the example
cp .env.example .env
```

Edit `.env` and fill in:
- `OPENCLAW_GATEWAY_TOKEN` — generate one with `openssl rand -hex 32`
- `OPENCLAW_CONFIG_DIR` and `OPENCLAW_WORKSPACE_DIR` — host paths for persistent data

```bash
# 2. Start the gateway
docker compose up -d openclaw-gateway

# 3. Allow the Control UI (required for non-loopback bind)
docker compose run --rm openclaw-cli \
  config set gateway.controlUi.allowedOrigins '["http://127.0.0.1:18789"]' --strict-json

# 4. Run onboarding (connects AI providers and messaging channels)
docker compose run --rm openclaw-cli onboard --mode local --no-install-daemon
```

Open `http://127.0.0.1:18789` and paste your token to access the Control UI.

---

## TrueNAS Scale setup

### 1. Create datasets

Create two datasets on your pool and set permissions to `568:568`:

| Dataset | Purpose |
|---|---|
| `/mnt/tank/openclaw/config` | Gateway config and tokens |
| `/mnt/tank/openclaw/workspace` | Agent workspaces |

**Storage → Dataset → Permissions → User: `568`, Group: `568`**

### 2. Pull the image

SSH into TrueNAS:

```bash
docker pull ghcr.io/ericrank/openclaw:latest
```

If the package is private, authenticate first:

```bash
echo $GITHUB_PAT | docker login ghcr.io -u ericrank --password-stdin
```

### 3. Configure and start

Copy `.env.example` to `.env` on TrueNAS, fill in your values with dataset paths, then:

```bash
docker compose up -d openclaw-gateway

docker compose run --rm openclaw-cli \
  config set gateway.controlUi.allowedOrigins \
  '["http://127.0.0.1:18789","http://<TRUENAS_IP>:18789"]' --strict-json

docker compose run --rm openclaw-cli onboard --mode local --no-install-daemon
```

Access the Control UI at `http://<TRUENAS_IP>:18789`.

Alternatively, install via **Apps → Custom App** in the TrueNAS UI using `docker-compose.yml` from this repo.
