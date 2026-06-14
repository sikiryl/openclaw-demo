# Docker Compose — โครงสร้างและการ deploy

[← กลับหน้ารวม](./README.md)

ไฟล์ [`docker-compose.yaml`](../docker-compose.yaml) นิยาม services ทั้งหมด volumes networks และ resource limits

---

## ภาพรวม services

```mermaid
flowchart TB
    subgraph host["Mac Host"]
        DC["docker compose"]
        OLL["Ollama :11434"]
    end

    subgraph containers["Containers"]
        BOT["openclaw-bot<br/>production-ai-bot"]
        DASH["bot-dashboard<br/>openclaw-monitor-ui"]
    end

    DC --> BOT
    DC --> DASH
    DASH -->|"depends_on: healthy"| BOT
    BOT -->|"host.docker.internal"| OLL
```

---

## Service 1: openclaw-bot

| รายการ | ค่า |
|--------|-----|
| Image | `ghcr.io/openclaw/openclaw` |
| Container name | `production-ai-bot` |
| Port | `18789:18789` |
| CPU / RAM | `0.5` CPU, `512m` RAM |
| Restart | `unless-stopped` |

### Volumes

```mermaid
flowchart LR
    H1["./.openclaw"] --> C1["/home/node/.openclaw"]
    H2["./workspace"] --> C2["workspace"]
    H3["./skills"] --> C3["workspace/skills"]
    H4["./agents/planner/*.md"] --> C4["workspace/planner/*.md :ro"]
    H5["./agents/executor/*.md"] --> C5["workspace/executor/*.md :ro"]
```

| Host path | Container path | โหมด |
|-----------|----------------|------|
| `.openclaw/` | `/home/node/.openclaw` | rw |
| `workspace/` | `.../workspace` | rw |
| `skills/` | `.../workspace/skills` | rw |
| `agents/planner/SOUL.md` | `.../workspace/planner/SOUL.md` | **ro** |
| `agents/planner/HEARTBEAT.md` | `.../workspace/planner/HEARTBEAT.md` | **ro** |
| `agents/executor/SOUL.md` | `.../workspace/executor/SOUL.md` | **ro** |
| `agents/executor/HEARTBEAT.md` | `.../workspace/executor/HEARTBEAT.md` | **ro** |

### Network

```yaml
extra_hosts:
  - "host.docker.internal:host-gateway"
```

ให้ container เรียก Ollama บน Mac ได้ที่ `http://host.docker.internal:11434`

### Health check

เรียก `http://127.0.0.1:18789/healthz` ทุก 30 วินาที — dashboard รอจน bot **healthy**

---

## Service 2: bot-dashboard

| รายการ | ค่า |
|--------|-----|
| Image | build `dashboard/Dockerfile` → `openclaw-dashboard:local` |
| Container name | `openclaw-monitor-ui` |
| Port | `3000:3001` (host:container) |
| User / group | รันเป็น `node` + `group_add: DOCKER_GID` |

### Volumes

| Host | Container | โหมด |
|------|-----------|------|
| `.openclaw/` | `/home/node/.openclaw` | ro |
| `workspace/` | `/app/workspace` | **rw** (credentials) |
| `agents/planner/*.md` | `/app/workspace/planner/` + flat `/app/workspace/SOUL.md` | ro |
| `docker.sock` | `/var/run/docker.sock` | ro |

---

## คำสั่งที่ใช้บ่อย

```bash
# เริ่มทั้ง stack
docker compose up -d

# ดูสถานะ + health
docker compose ps

# log
docker logs -f production-ai-bot
docker logs -f openclaw-monitor-ui

# restart เฉพาะบอท (หลังแก้ SOUL/HEARTBEAT)
docker compose restart openclaw-bot

# rebuild dashboard
docker compose build bot-dashboard && docker compose up -d bot-dashboard

# หยุดทั้งหมด
docker compose down
```

---

## ไฟล์ .env

ตัวแปรสำคัญ (ไม่ commit ขึ้น git):

| ตัวแปร | ใช้กับ |
|--------|--------|
| `TELEGRAM_BOT_TOKEN` | Telegram channel |
| `OPENCLAW_GATEWAY_TOKEN` | Control UI |
| `OLLAMA_BASE_URL` | URL Ollama |
| `OLLAMA_MODEL` | โมเดลแชท |
| `OLLAMA_IMAGE_MODEL` | โมเดลรูป |
| `DOCKER_GID` | สิทธิ์อ่าน docker.sock ใน dashboard |

---

## Resource limits ทำไมจำกัด?

```yaml
cpus: 0.5
mem_limit: 512m
```

| เหตุผล | อธิบาย |
|--------|--------|
| Demo บน laptop | กัน container กิน RAM จนเครื่องค้าง |
| โมเดลอยู่นอก container | งานหนักไปที่ Ollama บน host |

ถ้า bot ช้าหรือ OOM ลองเพิ่ม `mem_limit` เป็น `1g`

---

## Pull image จาก GHCR

```bash
docker logout ghcr.io   # ถ้า denied
docker compose pull
```

---

## รีเซ็ต state

```bash
docker compose down
rm -rf .openclaw
# จากนั้น onboard / config ใหม่ — ดู usage-guide.md
```

**อย่าลบ** `workspace/` ถ้ายังต้องการ exports และ pricing

---

## ความปลอดภัย

| หัวข้อ | คำแนะนำ |
|--------|---------|
| พอร์ต 18789, 3000 | อย่าเปิดสาธารณะโดยไม่มี auth |
| docker.sock ใน dashboard | เหมาะ lab/demo เท่านั้น |
| SOUL/HEARTBEAT ro | ป้องกันบอทแก้กฎเอง |

---

## ลิงก์ที่เกี่ยวข้อง

- [gateway.md](./gateway.md) — สิ่งที่รันใน openclaw-bot
- [dashboard.md](./dashboard.md) — bot-dashboard
- [usage-guide.md](./usage-guide.md) — ติดตั้งครั้งแรก
