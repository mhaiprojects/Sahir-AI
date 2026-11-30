# Docker quick start

Full reference: [../DOCKER.md](../DOCKER.md).

On **buspc**, native `venv` + host Ollama on **8765** is the daily driver; Docker is for other PCs or trials. Default compose publishes **8767** (not 8765); bundled Ollama stays on the compose network (host **11434** is not published by default).

## Requirements

- Docker Engine 24+ and Compose v2
- ~4–8 GB disk for small Ollama models + first-start voice downloads
- Web token file (auth on by default)

## Steps

```bash
git clone https://github.com/mhaiprojects/Sahir-AI.git
cd Sahir-AI
bash scripts/generate_web_token.sh
export SAHIR_WEB_TOKEN_FILE="$HOME/.config/jahash-secrets/sahir-web-token.txt"
cp .env.docker.example .env
# Optional: WEB_CERT_SAN=DNS:localhost,IP:127.0.0.1,IP:192.0.2.10
# Optional trial dirs: SAHIR_DATA_DIR, SAHIR_PIPER_DIR, SAHIR_SILERO_DIR (see root DOCKER.md)
```

```bash
docker compose -p sahir-docker-trial up -d --build
docker compose -p sahir-docker-trial logs -f voice-assistant
```

Open `https://<host-ip>:8767`, accept the self-signed certificate, log in at `/login` with your token.

**Host Ollama on buspc (optional):** `docker compose -f docker-compose.yml -f docker-compose.buspc.yml up` — app binds **8767** on the host; does not start a second Ollama container.

Debian/Ubuntu hosts: install Docker from Docker's official repo, add your user to the `docker` group, then follow the same steps (no `pacman` / Arch-only `install.sh` required).