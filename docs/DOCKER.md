# Docker deployment

**Canonical guide:** [../DOCKER.md](../DOCKER.md) (repo root).

That document covers the current compose defaults: web publish **8767→8765**, bundled Ollama **not** on host **11434**, default models **qwen3:0.6b** + **nomic-embed-text** (`llama3.1:8b` opt-in), **SAHIR_WEB_TOKEN_FILE** for auth, buspc / Vulkan / NVIDIA overlays, and the VPS PoC on **127.0.0.1:8768**.

Quick copy-paste steps: [docker-quickstart.md](docker-quickstart.md).