# คู่มือใช้งาน OpenClaw Demo (Step by Step)

> **เอกสาร ecosystem ฉบับเต็ม:** อ่าน [README.md](./README.md) สำหรับภาพรวม architecture, diagram และลิงก์ไปหน้ารายละเอียด (SOUL, HEARTBEAT, Gateway, Ollama, Dashboard ฯลฯ)

คู่มือนี้อธิบายวิธีติดตั้ง ตั้งค่า และใช้งาน OpenClaw Demo ตั้งแต่เริ่มต้นจนถึงการทดสอบระบบ

---

## สิ่งที่ต้องมีก่อนเริ่ม

- Docker Desktop หรือ Docker Engine + Docker Compose v2
- **Ollama** ติดตั้งบน Mac (หรือเครื่อง host) — [ollama.md](./ollama.md)
- RAM อย่างน้อย 4–8 GB สำหรับโมเดล `qwen3:8b`
- Telegram Bot Token (จาก [@BotFather](https://t.me/BotFather))

ตรวจสอบว่า Docker พร้อมใช้งาน:

```bash
docker --version
docker compose version
ollama --version
```

ดึงโมเดลบน host:

```bash
ollama pull qwen3:8b
ollama pull x/flux2-klein:4b-fp8   # ถ้าต้องการสร้างรูป
```

---

## โครงสร้างโปรเจกต์

```text
openclaw-demo/
├── docker-compose.yaml   # นิยาม services (บอท + dashboard)
├── .env                  # ค่า secret และ token (อย่า commit ขึ้น git)
├── agents/               # SOUL + HEARTBEAT ต่อ agent (mount :ro)
│   ├── planner/
│   │   ├── SOUL.md
│   │   └── HEARTBEAT.md
│   └── executor/
│       ├── SOUL.md
│       └── HEARTBEAT.md
├── workspace/            # ความจำ ไฟล์งาน exports pricing (volume)
├── skills/               # Python Skills ที่เพิ่มเอง
├── .openclaw/            # config และ state ของ OpenClaw
├── dashboard/            # Dockerfile build dashboard
└── docs/                 # เอกสาร ecosystem
```

### Services ที่รัน

| Service | Container | พอร์ต | หน้าที่ |
|---------|-------------|-------|---------|
| `openclaw-bot` | `production-ai-bot` | 18789 | OpenClaw Gateway + Telegram bot |
| `bot-dashboard` | `openclaw-monitor-ui` | 3000 | OpenClaw Dashboard (monitor) |

---

## ขั้นตอนที่ 1: ตั้งค่าไฟล์ `.env`

สร้างหรือแก้ไขไฟล์ `.env` ที่ root ของโปรเจกต์:

```bash
TELEGRAM_BOT_TOKEN=your-telegram-bot-token
OPENCLAW_GATEWAY_TOKEN=your-random-secret-token
OLLAMA_BASE_URL=http://host.docker.internal:11434
OLLAMA_MODEL=qwen3:8b
OLLAMA_IMAGE_MODEL=x/flux2-klein:4b-fp8
OLLAMA_API_KEY=ollama-local
DOCKER_GID=991
```

คำอธิบายแต่ละตัวแปร:

| ตัวแปร | ใช้ทำอะไร |
|--------|-----------|
| `TELEGRAM_BOT_TOKEN` | Token จาก BotFather |
| `OPENCLAW_GATEWAY_TOKEN` | รหัสเข้า OpenClaw Control UI |
| `OLLAMA_*` | ชี้ไป Ollama บน Mac host |
| `DOCKER_GID` | GID ของ docker.sock สำหรับแท็บ Docker |

สร้าง Gateway token แบบสุ่ม:

```bash
openssl rand -hex 24
```

---

## ขั้นตอนที่ 2: ดึงและ build images

```bash
cd openclaw-demo
```

ถ้า pull จาก `ghcr.io` แล้วขึ้น error `denied`:

```bash
docker logout ghcr.io
```

ดึง image บอท + build dashboard:

```bash
docker compose pull openclaw-bot
docker compose build bot-dashboard
```

Images:

- `ghcr.io/openclaw/openclaw` — ตัวบอทหลัก
- `openclaw-dashboard:local` — build จาก `dashboard/Dockerfile`

---

## ขั้นตอนที่ 3: ตั้งค่า OpenClaw ครั้งแรก

ถ้ามี `.openclaw/openclaw.json` อยู่แล้ว (clone จาก demo) ข้ามไปขั้นตอนที่ 4 ได้

### 3.1 สร้าง config พื้นฐาน

```bash
docker compose run --rm --no-deps --entrypoint node openclaw-bot \
  dist/index.js config set --batch-json '[{"path":"gateway.mode","value":"local"},{"path":"gateway.bind","value":"lan"},{"path":"gateway.controlUi.allowedOrigins","value":["http://localhost:18789","http://127.0.0.1:18789"]}]'
```

### 3.2 Onboard (Ollama)

```bash
./scripts/onboard.sh
```

หรือข้าม auth ถ้ามี `openclaw.json` ครบแล้ว:

```bash
./scripts/onboard.sh skip
```

คำสั่งเต็ม (ถ้าไม่ใช้สคริปต์):

```bash
source .env

docker compose run --rm --no-deps --entrypoint node openclaw-bot \
  dist/index.js onboard \
  --non-interactive \
  --accept-risk \
  --no-install-daemon \
  --auth-choice ollama \
  --custom-base-url "$OLLAMA_BASE_URL" \
  --custom-model-id "$OLLAMA_MODEL" \
  --gateway-auth token \
  --gateway-token "$OPENCLAW_GATEWAY_TOKEN" \
  --gateway-bind lan \
  --skip-channels \
  --skip-ui \
  --skip-health
```

> **หมายเหตุ (OpenClaw 2026.6.6+):** ไม่มี `--ollama-api-key` หรือ `--auth-choice ollama-api-key` แล้ว  
> ใช้ `--auth-choice ollama` + `--custom-base-url` แทน (ใน Docker ต้องชี้ `http://host.docker.internal:11434` ไม่ใช่ `127.0.0.1`)  
> ถ้ามี `openclaw.json` ครบแล้ว ใช้ `./scripts/onboard.sh skip` ได้เพื่อข้าม auth setup  
> **คำเตือน:** `onboard` อาจดึง model ทั้งหมดจาก Ollama มาใส่ config — ตรวจ `models.providers.ollama` หลังรัน

### 3.3 เชื่อม Telegram

```bash
source .env

docker compose run --rm --no-deps --entrypoint node openclaw-bot \
  dist/index.js channels add --channel telegram --token "$TELEGRAM_BOT_TOKEN"
```

ถ้าสำเร็จจะเห็น `Added Telegram account "default".`

รายละเอียด Telegram: [telegram.md](./telegram.md)

---

## ขั้นตอนที่ 4: เริ่มระบบ

```bash
docker compose up -d
```

ตรวจสอบสถานะ:

```bash
docker compose ps
```

ผลลัพธ์ที่ถูกต้อง:

- `production-ai-bot` — **healthy**
- `openclaw-monitor-ui` — **Up**

ดู log:

```bash
docker logs -f production-ai-bot
```

ควรเห็น:

```text
[gateway] ready
[telegram] [default] starting provider (@your_bot_username)
```

หยุด / รีสตาร์ท:

```bash
docker compose down
docker compose restart
```

---

## ขั้นตอนที่ 5: ใช้งานผ่าน Telegram

1. เปิด Telegram ค้นหาบอทของคุณ (เช่น `@nong_kai_bot`)
2. กด **Start** หรือส่ง `/start`
3. ส่งข้อความทดสอบ เช่น `สวัสดี`

บอทใช้บุคลิกจาก `agents/planner/SOUL.md` — ดู [soul.md](./soul.md)

### ทดสอบเพิ่ม

| คำสั่ง | ผลที่คาดหวัง |
|--------|--------------|
| `คุณทำงานที่ไหน` | ตอบว่าใน Docker container |
| `ส่งเป็นไฟล์ txt` | ได้ไฟล์ใน Telegram |
| `วาดรูป...` | ได้รูป PNG (ต้องมี flux บน host) |

---

## ขั้นตอนที่ 6: OpenClaw Control UI

```text
http://localhost:18789/?token=<OPENCLAW_GATEWAY_TOKEN>
```

Approve device ครั้งแรก:

```bash
docker exec production-ai-bot node dist/index.js devices list
docker exec production-ai-bot node dist/index.js devices approve <requestId>
```

รายละเอียด: [gateway.md](./gateway.md)

---

## ขั้นตอนที่ 7: Dashboard

```text
http://localhost:3000
```

ลงทะเบียน username/password ครั้งแรก (เก็บใน `workspace/data/credentials.json`)

แท็บที่ใช้ได้ดี: Sessions, Costs, Docker, Live Feed (กด Start)

แท็บที่มักว่างใน Docker: Services Status, TEMP, Logs — ดู [dashboard.md](./dashboard.md)

---

## ขั้นตอนที่ 8: Checklist ทดสอบ

```bash
docker compose ps
docker exec production-ai-bot node dist/index.js status
docker exec production-ai-bot node dist/index.js channels list
docker exec production-ai-bot node dist/index.js models list
```

End-to-end:

1. แชท Telegram ได้คำตอบ
2. Control UI แชทได้
3. Dashboard โหลดได้ + Costs แสดงตัวเลข
4. `docker compose restart` แล้ว Telegram ยังทำงาน

---

## คำสั่ง CLI ที่ใช้บ่อย

```bash
docker exec production-ai-bot node dist/index.js status
docker exec production-ai-bot node dist/index.js status --deep
docker exec production-ai-bot node dist/index.js config get gateway.mode
docker logs production-ai-bot --tail 100
docker logs -f production-ai-bot
```

---

## แก้บุคลิก งบประมาณ Skills

| ไฟล์ | เอกสาร | หลังแก้ |
|------|--------|---------|
| `agents/planner/SOUL.md` | [soul.md](./soul.md) | `docker compose restart openclaw-bot` |
| `agents/planner/HEARTBEAT.md` | [heartbeat.md](./heartbeat.md) | เหมือนด้านบน |
| `agents/executor/SOUL.md` | [soul.md](./soul.md) | เหมือนด้านบน |
| `skills/` | [workspace.md](./workspace.md) | restart บอท |

---

## แก้ปัญหาเบื้องต้น

### บอท unhealthy

```bash
docker logs production-ai-bot --tail 50
```

| Log | วิธีแก้ |
|-----|---------|
| Missing config | ทำขั้นตอนที่ 3 ใหม่ |
| Refusing to bind gateway... | ใส่ `OPENCLAW_GATEWAY_TOKEN` |
| Ollama connection error | เปิด Ollama บน Mac, ตรวจ `ollama list` |

### Telegram ไม่ตอบ

1. `docker logs -f production-ai-bot`
2. `channels list` — ตรวจ token
3. ตรวจ `allowFrom` ใน `openclaw.json` — [telegram.md](./telegram.md)
4. คุยกับบอทจริง ไม่ใช่ BotFather

### Dashboard Docker tab permission denied

ตั้ง `DOCKER_GID` ใน `.env` ให้ตรงกับ group ของ `docker.sock` — [dashboard.md](./dashboard.md)

### รูปสร้างไม่ได้

```bash
ollama pull x/flux2-klein:4b-fp8
```

### รีเซ็ต config

```bash
docker compose down
rm -rf .openclaw
# ทำขั้นตอนที่ 3 ใหม่
```

---

## พอร์ตและ URL สรุป

| บริการ | URL |
|--------|-----|
| OpenClaw Control UI | `http://localhost:18789/?token=<OPENCLAW_GATEWAY_TOKEN>` |
| Dashboard | `http://localhost:3000` |
| Ollama (host) | `http://localhost:11434` |

---

## ความปลอดภัย

- อย่า commit `.env`
- อย่าเปิดพอร์ต 18789/3000 สู่ internet โดยไม่มี protection
- `agents/*/SOUL.md` และ `agents/planner/HEARTBEAT.md` mount read-only
- docker.sock ใน dashboard เหมาะ lab/demo

---

## อ้างอิง

- [Ecosystem Overview](./README.md)
- [OpenClaw Docker docs](https://docs.openclaw.ai/install/docker)
- [openclaw-dashboard](https://github.com/tugcantopaloglu/openclaw-dashboard)
