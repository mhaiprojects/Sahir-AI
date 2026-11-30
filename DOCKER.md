# Docker deployment

**On buspc (this dev machine), the daily driver is native `venv` + host Ollama on `127.0.0.1:11434` and systemd `voice-assistant-web.service` on port 8765.** Docker is the **portable / other-PC / VPS** path only. Do not enable native systemd web units and Docker publish of 8765 at the same time.

The default stack (`docker-compose.yml`) runs the **full** image (Whisper + Piper + Silero VAD) with a **bundled Ollama** container. Browser microphone capture is client-side; the app serves **HTTPS** so LAN devices can use the mic (`/dev/snd` is not passed into the container).

## Phase 1 decisions (compose defaults)

| Topic | Choice |
|-------|--------|
| LLM defaults | `qwen3:0.6b` + `nomic-embed-text`; `llama3.1:8b` opt-in only |
| Host ports | Web **8767→8765**; Ollama **not** published on 11434 |
| Voice assets | Download on first start (`PRELOAD_*=0`); Silero → `models/silero/` |
| AMD buspc GPU | Vulkan overlay for bundled Ollama; never `:rocm` on gfx1012 |
| NVIDIA | `docker-compose.gpu.yml` only |
| Auth | `WEB_AUTH_ENABLED=true`; mount token via `SAHIR_WEB_TOKEN_FILE` |
| Trials | `docker compose -p sahir-docker-trial` + `SAHIR_DATA_DIR` overrides |

## Requirements

- Docker Engine 24+ and Docker Compose v2
- ~4–8 GB free disk for small Ollama models + voice downloads on first start
- Optional: NVIDIA Container Toolkit **or** AMD Vulkan devices (see overlays below)

## Quick start (portable / another PC)

1. Copy the repository to the target machine.

2. Generate a web token on the host (if you do not already have one):

   ```bash
   bash scripts/generate_web_token.sh
   export SAHIR_WEB_TOKEN_FILE="$HOME/.config/jahash-secrets/sahir-web-token.txt"
   ```

3. Create config (optional — compose works without a committed `.env`):

   ```bash
   cp .env.docker.example .env
   ```

4. (Recommended) Point trial data away from a live `./data` tree:

   ```bash
   export SAHIR_DATA_DIR=/tmp/sahir-docker-trial/data
   export SAHIR_PIPER_DIR=/tmp/sahir-docker-trial/models/piper
   export SAHIR_SILERO_DIR=/tmp/sahir-docker-trial/models/silero
   mkdir -p "$SAHIR_DATA_DIR" "$SAHIR_PIPER_DIR" "$SAHIR_SILERO_DIR"
   ```

5. Add your LAN IP to the TLS certificate SAN in `.env` (`WEB_CERT_SAN=...`), then remove old certs if regenerating:

   ```bash
   rm -f "${SAHIR_DATA_DIR:-./data}/certs/web.crt" "${SAHIR_DATA_DIR:-./data}/certs/web.key"
   ```

6. Build and start:

   ```bash
   docker compose -p sahir-docker-trial up -d --build
   ```

7. Watch first-start progress (Ollama pulls + Piper + Silero + Whisper cache):

   ```bash
   docker compose -p sahir-docker-trial logs -f voice-assistant
   docker compose -p sahir-docker-trial logs -f ollama
   ```

8. Open:

   ```
   https://<host-ip>:8767
   ```

   Accept the self-signed certificate. Log in at `/login` with the token from `SAHIR_WEB_TOKEN_FILE`.

Hardcoded `container_name` values are **not** used so multiple projects (`-p sahir-docker-trial`) can coexist.

## Ports

| Port | Role |
|------|------|
| **8767** (host) → 8765 (container) | Web UI HTTPS (default publish) |
| 8765 (host) | **Reserved** for native systemd on buspc — compose does not use it by default |
| 11434 | Bundled Ollama **compose network only** — not published to the host by default |

Optional Ollama host publish is **off** unless you add an explicit override with a non-default host port (never default-map 11434). See comments in `.env.docker.example`.

## Volumes

| Host path | Container | Purpose |
|-----------|-----------|---------|
| `${SAHIR_DATA_DIR:-./data}` | `/app/data` | SQLite, logs, TLS certs, Whisper HF cache |
| `${SAHIR_PIPER_DIR:-./models/piper}` | `/app/models/piper` | Piper ONNX |
| `${SAHIR_SILERO_DIR:-./models/silero}` | `/app/models/silero` | Silero VAD ONNX |
| Docker volume `ollama_data` | Ollama models | Bundled Ollama only |

## Web authentication

`WEB_AUTH_ENABLED=true` by default. Mount the token file before `compose up`:

```bash
export SAHIR_WEB_TOKEN_FILE="$HOME/.config/jahash-secrets/sahir-web-token.txt"
```

Compose wires `WEB_AUTH_TOKEN_FILE=/run/secrets/web_token` from that path. Alternatively set `WEB_AUTH_TOKEN` in `.env` for lab-only setups (never commit).

- **`/api/health`** is public (minimal body when unauthenticated).
- Other HTTP APIs and `/ws/voice` require Bearer token or login cookie.
- If auth is on and no token is configured, the app **fails closed** (`bot.py --web` exits at startup on native; container exits if misconfigured).

Isolated lab: `WEB_AUTH_ENABLED=false` in `.env` (not recommended on LAN).

## buspc: host Ollama overlay

Native venv + host Ollama stays the daily driver. To run the **app** in Docker against **host** Ollama without a second Ollama container:

```bash
export SAHIR_WEB_TOKEN_FILE=...
docker compose -f docker-compose.yml -f docker-compose.buspc.yml -p sahir-docker-trial up -d --build
```

- `network_mode: host` on the app — binds **8767** via `WEB_PORT=8767` (8765 stays with systemd).
- Bundled `ollama` service is profile-gated and does not start.
- `OLLAMA_HOST=http://127.0.0.1:11434`

## GPU overlays

| File | Use when |
|------|----------|
| `docker-compose.gpu.yml` | **NVIDIA only** — passes GPUs to Ollama and sets `WHISPER_DEVICE=cuda` |
| `docker-compose.vulkan.yml` | **AMD Vulkan** discrete GPU for bundled Ollama (`OLLAMA_VULKAN=1`, `/dev/kfd`, `/dev/dri`) |

Do **not** use `ollama/ollama:rocm` or `HSA_OVERRIDE_GFX_VERSION` on RX 5500 / gfx1012. Vulkan path: [Ollama Docker — Vulkan](https://docs.ollama.com/docker#vulkan).

Not needed when using host Ollama (buspc overlay).

## Cursor CLI overlay

`cursor-agent` is **unsupported** inside a standalone container. `docker-compose.cursor.yml` only mounts the host binary and workspace (buspc experimentation). It needs the host user's `cursor-agent login` state and may still fail for shell tools. **Never** bake `CURSOR_API_KEY` into the image.

## Image targets

| Target | Contents |
|--------|----------|
| **minimal** | Agent stack, auth, activity UI; `WEB_VOICE_ENABLED=false` |
| **full** (default build) | minimal + `requirements-docker-voice.txt` (Whisper, Piper; Silero fetched at runtime) |

```bash
docker build --target minimal -t sahir:minimal .
docker build --target full -t sahir:full .
```

`PRELOAD_WHISPER=0` and `PRELOAD_PIPER=0` by default — models land in volumes on first start. Set build-args to `1` only for offline/air-gapped images.

Piper is the default TTS (~60 MB voice). Kokoro / sherpa-onnx are **opt-in later** (`requirements-docker-kokoro.txt` is documentation only).

## systemd (native buspc — not part of Docker)

Unit templates live in `systemd/`. Install with `bash scripts/install_systemd.sh`. **`install_systemd.sh --enable` refuses** if something already serves port 8765.

- `voice-assistant-web.service` — `bot.py --web` (HTTPS UI).
- `voice-assistant.service` — desktop PTT/wake (no `--web`).

Do **not** enable both native web and Docker on the same host port. Docker docs do not ask you to enable systemd units.

## VPS proof of concept

`docker-compose.vps.yml` runs a **minimal** CPU stack bound to **`127.0.0.1:8768`** with auth via `SAHIR_POC_SECRET_FILE`. It does **not** publish 8765 or 11434.

**Approved remote access for a real VPS:** join the machine with **Tailscale** (or similar) and hit `https://127.0.0.1:8768` on the server — **not** a public Caddy/443 reverse proxy. The commented Caddy service in the compose file is intentional.

Local smoke (from repo root):

```bash
TOKEN_DIR=$(mktemp -d)
head -c 32 /dev/urandom | base64 | tr -d '/+=' | head -c 32 >"$TOKEN_DIR/web_token.txt"
export SAHIR_POC_SECRET_FILE="$TOKEN_DIR/web_token.txt"
timeout 900 docker compose -f docker-compose.vps.yml up -d --build
curl -sk https://127.0.0.1:8768/api/health | head
TOKEN=$(tr -d '\n' <"$TOKEN_DIR/web_token.txt")
curl -sk -H "Authorization: Bearer $TOKEN" https://127.0.0.1:8768/api/projects
timeout 120 docker compose -f docker-compose.vps.yml down -v --rmi local
rm -rf "$TOKEN_DIR"
```

Trial resources use project name `sahir-vps-poc` and label `com.sahir.trial=jw12`.

### Still needed for a production VPS

- [ ] VPS + firewall allowing **Tailscale** (not public 443 to Sahir by default)
- [ ] Off-site backups for app data and Ollama volume
- [ ] Monitoring, log rotation, upgrade process
- [ ] (Optional) Let's Encrypt only if you deliberately choose a public edge — not the default PoC path

## Commands

```bash
docker compose -p sahir-docker-trial ps
docker compose -p sahir-docker-trial logs -f voice-assistant
docker compose -p sahir-docker-trial restart voice-assistant
docker compose -p sahir-docker-trial down
docker compose -p sahir-docker-trial down -v   # removes bundled Ollama volume
```

Health: `curl -k https://localhost:8767/api/health` (or 8768 for VPS PoC).

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Mic blocked on phone/tablet | Use `https://`; add LAN IP to `WEB_CERT_SAN`; regenerate certs in data volume |
| Voice uses energy VAD | Ensure `models/silero/silero_vad.onnx` exists (`scripts/setup_silero.sh`); check volume mount |
| Ollama errors | `docker compose logs ollama`; verify pulls in voice-assistant logs (`qwen3:0.6b`, `nomic-embed-text`) |
| Auth 503 / container exit | Set `SAHIR_WEB_TOKEN_FILE` or `WEB_AUTH_TOKEN` |
| Port clash with native 8765 | Use default `WEB_PUBLISH_PORT=8767` or buspc overlay with `WEB_PORT=8767` |
| Old UI | Hard refresh (Ctrl+Shift+R) |

## Security

Shared-token auth when `WEB_AUTH_ENABLED=true`. Mount tokens via secrets or env — never commit. For VPS, prefer Tailscale-to-localhost over exposing the UI on the public internet without extra hardening.