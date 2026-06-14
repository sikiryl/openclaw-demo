# Gateway และ openclaw.json

[← กลับหน้ารวม](./README.md)

**OpenClaw Gateway** คือหัวใจของระบบ — process เดียวที่รับข้อความจาก Telegram / Control UI จัดการ agent เรียกโมเดล และใช้ tools

Config หลักอยู่ที่ [`.openclaw/openclaw.json`](../.openclaw/openclaw.json)

---

## Gateway ใน Docker

```mermaid
flowchart TB
    subgraph container["production-ai-bot"]
        CMD["node dist/index.js gateway<br/>--bind lan --port 18789"]
        CFG["openclaw.json"]
        AGENT["agent: main"]
        CMD --> CFG --> AGENT
    end

    P18789["localhost:18789"] --> CMD
    TG["Telegram API"] <--> AGENT
    OLLAMA["host.docker.internal:11434"] <--> AGENT
```

| รายการ | ค่า |
|--------|-----|
| Container | `production-ai-bot` |
| Command | `gateway --bind lan --port 18789` |
| Health check | `GET /healthz` |
| Resource | CPU 0.5, RAM 512MB |

---

## ส่วนสำคัญใน openclaw.json

### 1. Gateway (Control UI)

```json
"gateway": {
  "mode": "local",
  "bind": "lan",
  "port": 18789,
  "auth": { "mode": "token", "token": "..." }
}
```

| ฟิลด์ | ความหมาย |
|-------|----------|
| `mode: local` | รันบนเครื่องนี้ ไม่ใช้ cloud gateway |
| `bind: lan` | ฟังทุก interface ใน container (เทียบเท่า `0.0.0.0:18789` ภายใน Docker) — **ไม่ใช่** `127.0.0.1` |
| `auth.token` | รหัสเข้า Control UI — sync กับ `OPENCLAW_GATEWAY_TOKEN` ใน `.env` |

> **อย่าใส่ `0.0.0.0` ใน `gateway.bind` โดยตรง** — OpenClaw รับแค่โหมดชื่อ: `loopback`, `lan`, `tailnet`, `auto`, `custom`  
> ใน Docker ใช้ `lan` (หรือ env `OPENCLAW_GATEWAY_BIND=lan`) ซึ่งฟัง `0.0.0.0` อยู่แล้ว และ `ports: 18789:18789` จะ forward จาก Mac เข้า container ได้  
> ถ้าใช้ `loopback` แทน `lan` จริง ๆ ถึงจะทำให้ host เข้า `:18789` ไม่ได้ — **ปัญหา token ไม่เกี่ยวกับ bind ใน setup ปัจจุบัน**

**เข้าใช้ (แนะนำ — ใส่ token ใน URL fragment):**

```text
http://127.0.0.1:18789/#token=<OPENCLAW_GATEWAY_TOKEN>
```

> ใช้ `#token=` ไม่ใช่ `?token=` — fragment ไม่ถูกส่งไป server ปลอดภัยกว่า และช่วยให้ UI อ่าน token ก่อน auto-reconnect

### Docker: ทำไม Connect ไม่ได้ / ขึ้น rate limit?

**ไม่ใช่เพราะไม่ได้ bind `0.0.0.0`** — config ปัจจุบันใช้ `lan` ซึ่งฟังทุก interface ใน container แล้ว (ตรวจได้จาก log: `Gateway is binding to a non-loopback address`)

สาเหตุที่พบบ่อย:

เมื่อรันใน Docker เบราว์เซอร์บน Mac จะถูก gateway เห็นเป็น IP ภายใน Docker (`172.x`) **ไม่ใช่ loopback** จึงต้อง:

1. ใส่ **Gateway Token** ที่ถูกต้อง (จาก `.env` = `gateway.auth.token`)
2. **Approve device pairing** ครั้งแรก (ถ้าขึ้น `pairing required`) — หรือเปิด `dangerouslyDisableDeviceAuth: true` สำหรับ demo
3. หลีกเลี่ยง error `too many failed authentication attempts`:
   - UI เก็บ error เก่าใน **browser site data** — ต้องลบ cookies/site data ของ `127.0.0.1` และ `localhost`
   - แท็บเก่าที่เปิด `:18789` ค้างอยู่จะ reconnect โดยไม่มี token → โดนล็อกเร็วมาก
   - Demo ตั้ง `gateway.auth.rateLimit.lockoutMs: 0` แล้ว

สคริปต์ช่วย (restart + แสดง URL + token ใหม่):

```bash
chmod +x scripts/connect-control-ui.sh
./scripts/connect-control-ui.sh
```

ขั้นตอนมือ:

```bash
docker compose restart openclaw-bot
# รอ ~20 วินาที จน healthy
```

1. เปิด **Incognito** ไปที่ `http://127.0.0.1:18789/#token=...`
2. Overview → กด **Connect ครั้งเดียว** (อย่ากดซ้ำ)
3. ถ้าต้อง pairing:

```bash
docker exec production-ai-bot node dist/index.js devices list
docker exec production-ai-bot node dist/index.js devices approve <requestId>
```

4. กด Connect อีกครั้ง

---

### 2. Channels — Telegram

```json
"channels": {
  "telegram": {
    "enabled": true,
    "dmPolicy": "allowlist",
    "allowFrom": ["1890857377"],
    "mediaMaxMb": 50
  }
}
```

| ฟิลด์ | ความหมาย |
|-------|----------|
| `dmPolicy: allowlist` | รับ DM เฉพาะ user id ในรายการ |
| `allowFrom` | Telegram user id ที่อนุญาต |
| `mediaMaxMb` | ขนาดไฟล์ส่ง/รับสูงสุด |

รายละเอียดเพิ่ม: [telegram.md](./telegram.md)

---

### 3. Agent และโมเดล

```json
"agents": {
  "defaults": {
    "model": { "primary": "ollama/qwen3:8b" },
    "workspace": "/home/node/.openclaw/workspace"
  }
}
```

โมเดลหลักสำหรับแชทและตัดสินใจใช้ tools คือ **qwen3:8b** ผ่าน Ollama

---

### 4. Tools

```json
"tools": {
  "profile": "messaging",
  "alsoAllow": ["write", "read", "exec"]
}
```

| Tool | ใช้ทำอะไรใน demo นี้ |
|------|---------------------|
| `messaging` (profile) | ส่งข้อความ/ไฟล์ Telegram |
| `write` / `read` | สร้างไฟล์ใน workspace/exports |
| `exec` | รัน `ollama-image.mjs`, `make-docx.py` |

Tools เหล่านี้ทำให้บอททำตามคำสั่งใน [SOUL.md](./soul.md) ได้

---

### 5. Models provider — Ollama

```json
"models": {
  "providers": {
    "ollama": {
      "baseUrl": "http://host.docker.internal:11434",
      "models": [
        { "id": "qwen3:8b", ... },
        { "id": "x/flux2-klein:4b-fp8", ... }
      ]
    }
  }
}
```

- `qwen3:8b` — แชทและ orchestration
- `flux2-klein` — ลงทะเบียนใน config แต่ **สร้างรูปจริงผ่าน script** ไม่ใช่ tool `image_generate`

ดู [ollama.md](./ollama.md)

---

## Session และ state

```mermaid
flowchart LR
    GW["Gateway"] --> LOG[".openclaw/agents/main/sessions/*.jsonl"]
    LOG --> DASH["Dashboard อ่าน session"]
    LOG --> COST["คำนวณ Costs"]
```

| โฟลเดอร์ | เก็บอะไร |
|----------|----------|
| `.openclaw/agents/main/sessions/` | ประวัติแชทแต่ละ session (`.jsonl`) |
| `.openclaw/logs/` | config health, diagnostic |
| `workspace/` | ไฟล์ที่บอทสร้าง |

`session.dmScope: per-channel-peer` = แยก session ต่อคู่สนทนา (เช่น ต่อ Telegram user)

---

## Environment variables ที่เกี่ยวข้อง

จาก `docker-compose.yaml` และ `.env`:

| ตัวแปร | หน้าที่ |
|--------|---------|
| `OPENCLAW_GATEWAY_TOKEN` | token เข้า Control UI |
| `OPENCLAW_STATE_DIR` | path `.openclaw` |
| `OPENCLAW_WORKSPACE_DIR` | path workspace |
| `TELEGRAM_BOT_TOKEN` | token บอท Telegram |
| `OLLAMA_BASE_URL` | URL Ollama บน host |
| `OLLAMA_MODEL` | โมเดลแชท (default `qwen3:8b`) |
| `OLLAMA_IMAGE_MODEL` | โมเดลรูปสำหรับ script |

---

## คำสั่ง CLI ที่ใช้บ่อย

```bash
# สถานะ gateway
docker exec production-ai-bot node dist/index.js status

# ดู channels
docker exec production-ai-bot node dist/index.js channels list

# ดู models
docker exec production-ai-bot node dist/index.js models list

# อ่าน config
docker exec production-ai-bot node dist/index.js config get gateway.mode
```

---

## แก้ config อย่างปลอดภัย

1. แก้ `openclaw.json` บน host (volume mount)
2. หรือใช้ `docker compose run ... config set`
3. `docker compose restart openclaw-bot`
4. ตรวจ `docker compose ps` ว่า **healthy**

Backup อัตโนมัติ: `.openclaw/openclaw.json.last-good`
