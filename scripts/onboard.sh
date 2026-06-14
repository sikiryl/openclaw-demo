#!/usr/bin/env bash
# Onboard OpenClaw สำหรับ Docker + Ollama บน Mac (OpenClaw 2026.6.6+)
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  echo "ไม่พบ .env — สร้างจาก .env.example หรือคัดลอกจาก demo ก่อน" >&2
  exit 1
fi

# shellcheck disable=SC1091
source .env

: "${OLLAMA_BASE_URL:=http://host.docker.internal:11434}"
: "${OLLAMA_MODEL:=qwen3:8b}"
: "${OPENCLAW_GATEWAY_TOKEN:?ตั้ง OPENCLAW_GATEWAY_TOKEN ใน .env}"

MODE="${1:-ollama}"

echo "→ OpenClaw onboard (mode: ${MODE})..."

ARGS=(
  dist/index.js onboard
  --non-interactive
  --accept-risk
  --no-install-daemon
  --gateway-auth token
  --gateway-token "$OPENCLAW_GATEWAY_TOKEN"
  --gateway-bind lan
  --skip-channels
  --skip-ui
  --skip-health
)

case "$MODE" in
  ollama)
    ARGS+=(--auth-choice ollama --custom-base-url "$OLLAMA_BASE_URL" --custom-model-id "$OLLAMA_MODEL")
    ;;
  skip)
    ARGS+=(--auth-choice skip)
    echo "  (ข้าม auth — ใช้เมื่อมี openclaw.json ครบแล้ว)"
    ;;
  *)
    echo "Usage: $0 [ollama|skip]" >&2
    echo "  ollama  — ตั้งค่า Ollama provider (default)" >&2
    echo "  skip    — ข้าม auth, อัปเดต gateway/workspace เท่านั้น" >&2
    exit 1
    ;;
esac

docker compose run --rm --no-deps --entrypoint node openclaw-bot "${ARGS[@]}"

echo ""
echo "✓ Onboard เสร็จแล้ว"
echo "  ถ้า config ถูก onboard ทับ (models/tools) ให้ตรวจ .openclaw/openclaw.json"
echo "  จากนั้น: docker compose up -d"
