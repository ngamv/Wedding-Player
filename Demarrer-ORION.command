#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ "$(uname -s)" == Darwin ]] || { echo "Ce script est réservé à macOS."; exit 1; }
echo "Architecture : $(uname -m)"
sw_vers
echo "RAM : $(($(sysctl -n hw.memsize)/1073741824)) Gio"
[[ -f docker-compose.prod.yml && -f .env.example ]] || { echo "Placez ce script à la racine du projet extrait."; exit 1; }
command -v docker >/dev/null || { echo "Installez Docker Desktop : https://www.docker.com/products/docker-desktop/"; exit 1; }
command -v ollama >/dev/null || { echo "Installez Ollama compatible avec votre Mac : https://ollama.com/download"; exit 1; }
docker info >/dev/null 2>&1 || { echo "Démarrez Docker Desktop puis relancez."; exit 1; }
docker compose version
if [[ ! -f .env ]]; then
  (umask 077; printf 'JWT_SECRET=%s\nADMIN_PASSWORD=%s\nOLLAMA_MODEL=qwen2.5:3b\n' "$(openssl rand -hex 32)" "$(openssl rand -hex 16)" > .env)
  echo "Identifiants générés dans .env (à conserver en privé)."
fi
chmod 600 .env
export BIND_ADDRESS=127.0.0.1 NTFY_BIND_ADDRESS=127.0.0.1 AUTH_ENABLED=true LLM_PROVIDER=ollama
export OLLAMA_BASE_URL=http://host.docker.internal:11434 CORS_ORIGINS=http://localhost
export OPENAI_API_KEY="" ANTHROPIC_API_KEY="" OPENAI_BASE_URL=""
export OLLAMA_MODEL=qwen2.5:3b
curl -fsS http://127.0.0.1:11434/api/tags >/dev/null || { echo "Démarrez Ollama puis relancez."; exit 1; }
ollama pull "$OLLAMA_MODEL"
docker compose -f docker-compose.prod.yml config --quiet
docker compose -f docker-compose.prod.yml up -d --build --wait --wait-timeout 300
open http://localhost
