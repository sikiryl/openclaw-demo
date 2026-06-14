#!/usr/bin/env bash
# ช่วยเปิด OpenClaw Control UI หลัง restart gateway
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  echo "ไม่พบ .env" >&2
  exit 1
fi

# shellcheck disable=SC1091
source .env

if [[ -z "${OPENCLAW_GATEWAY_TOKEN:-}" ]]; then
  echo "ไม่พบ OPENCLAW_GATEWAY_TOKEN ใน .env" >&2
  exit 1
fi

URL="http://127.0.0.1:18789/#token=${OPENCLAW_GATEWAY_TOKEN}"

echo "→ restart gateway..."
docker compose restart openclaw-bot >/dev/null

echo "→ รอ gateway healthy..."
for _ in $(seq 1 30); do
  if curl -fsS http://127.0.0.1:18789/healthz >/dev/null 2>&1; then
    break
  fi
  sleep 2
done

if ! curl -fsS http://127.0.0.1:18789/healthz >/dev/null 2>&1; then
  echo "gateway ยังไม่ healthy — ดู log: docker logs production-ai-bot --tail 30" >&2
  exit 1
fi

echo ""
echo "✓ Gateway พร้อมแล้ว (token ใหม่ + ปิด auth lockout สำหรับ demo)"
echo ""
echo "ทำตามนี้:"
echo "  1. ปิดทุกแท็บ :18789 (รวม localhost และ 127.0.0.1)"
echo "  2. Chrome → Settings → Privacy → Delete browsing data"
echo "     เลือก 'Cookies and site data' สำหรับ 127.0.0.1 และ localhost"
echo "     (หรือใช้ Incognito หลังปิดแท็บเก่า)"
echo "  3. เปิด URL นี้:"
echo ""
echo "  ${URL}"
echo ""
echo "  4. Overview → วาง token ในช่อง Gateway Token (ถ้ายังว่าง)"
echo "     แล้วกด Connect ครั้งเดียว"
echo ""

if command -v open >/dev/null 2>&1; then
  read -r -p "เปิด Chrome Incognito ตอนนี้? [y/N] " ans
  if [[ "${ans:-}" =~ ^[Yy]$ ]]; then
    if open -na "Google Chrome" --args --incognito "${URL}" 2>/dev/null; then
      echo "เปิด Chrome Incognito แล้ว"
    else
      echo "เปิด Incognito เอง แล้ววาง URL ด้านบน"
    fi
  fi
fi
