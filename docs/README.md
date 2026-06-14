# OpenClaw Demo — Ecosystem Overview

เอกสารชุดนี้อธิบายว่าโปรเจกต์ **openclaw-demo** ทำงานร่วมกันอย่างไร ในภาษาที่เข้าใจง่าย พร้อม diagram และลิงก์ไปหน้ารายละเอียดแต่ละส่วน

---

## สรุปสั้น ๆ

โปรเจกต์นี้คือ **บอท AI บน Telegram** ที่รันใน Docker โดยใช้ **Ollama บน Mac** เป็นโมเดล (ไม่เสียค่า API) และมี **Dashboard** สำหรับดู session, ค่าใช้จ่ายจำลอง และสถานะ container

| ส่วน | ทำอะไร |
|------|--------|
| **Telegram** | ช่องทางคุยกับผู้ใช้ (`@nong_kai_bot`) |
| **OpenClaw Gateway** | สมองกลาง — รับข้อความ, เรียกโมเดล, ใช้ tools |
| **Ollama (บน Mac)** | โมเดล `qwen3:8b` (แชท) + `flux2-klein` (สร้างรูป) |
| **SOUL.md** | กำหนดบุคลิกและกฎของบอท |
| **HEARTBEAT.md** | งบประมาณ, rate limit, timeout |
| **Workspace** | ไฟล์งาน, exports, pricing, scripts |
| **Dashboard** | หน้าจอ monitor ที่ `localhost:3000` |

---

## ภาพรวมสถาปัตยกรรม

```mermaid
flowchart TB
    subgraph User["ผู้ใช้"]
        TG["Telegram App"]
        WEB["Control UI<br/>localhost:18789"]
        DASH["Dashboard<br/>localhost:3000"]
    end

    subgraph Docker["Docker Compose"]
        BOT["openclaw-bot<br/>production-ai-bot<br/>:18789"]
        MON["bot-dashboard<br/>openclaw-monitor-ui<br/>:3000"]
    end

    subgraph Host["Mac Host"]
        OLLAMA["Ollama :11434<br/>qwen3:8b + flux2-klein"]
    end

    subgraph Files["ไฟล์บน Host"]
        SOUL["SOUL.md (ro)"]
        HB["HEARTBEAT.md (ro)"]
        WS["workspace/"]
        OC[".openclaw/"]
    end

    TG <-->|"ข้อความ / ไฟล์ / รูป"| BOT
    WEB <-->|"token auth"| BOT
    DASH -->|"อ่าน session + docker.sock"| OC
    DASH --> WS
    BOT -->|"LLM API"| OLLAMA
    BOT --> SOUL
    BOT --> HB
    BOT --> WS
    BOT --> OC
    MON -.->|"depends_on healthy"| BOT
```

---

## โฟลว์ข้อความ (แชทปกติ)

```mermaid
sequenceDiagram
    participant U as ผู้ใช้ (Telegram)
    participant T as Telegram API
    participant G as OpenClaw Gateway
    participant S as SOUL.md + HEARTBEAT.md
    participant O as Ollama (qwen3:8b)

    U->>T: ส่งข้อความ
    T->>G: webhook / polling
    G->>S: อ่านกฎบุคลิก + งบประมาณ
    G->>O: เรียกโมเดล + tools
    O-->>G: คำตอบ
    G->>T: ส่งข้อความกลับ
    T-->>U: แสดงคำตอบ
    G->>G: บันทึก session (.jsonl)
```

---

## โฟลว์ส่งไฟล์ / รูป

```mermaid
flowchart LR
    A["ผู้ใช้ขอไฟล์/รูป"] --> B["qwen3:8b วางแผน"]
    B --> C{ประเภท}
    C -->|.txt| D["write → exports/"]
    C -->|.docx| E["write + make-docx.py"]
    C -->|รูป| F["exec ollama-image.mjs"]
    F --> G["Ollama flux2-klein บน Mac"]
    G --> H["exports/image-*.png"]
    D --> I["message tool ส่ง Telegram"]
    E --> I
    H --> I
```

---

## โครงสร้างโฟลเดอร์

```text
openclaw-demo/
├── docker-compose.yaml      # นิยาม services
├── .env                     # token และค่าลับ (อย่า commit)
├── SOUL.md                  # บุคลิกบอท (mount read-only)
├── HEARTBEAT.md             # งบ + rate limit (mount read-only)
├── .openclaw/               # config + session logs ของ OpenClaw
│   └── openclaw.json        # gateway, telegram, models, tools
├── workspace/               # ไฟล์งานของบอท
│   ├── exports/             # ไฟล์ที่ส่งให้ผู้ใช้
│   ├── scripts/             # ollama-image.mjs, make-docx.py
│   └── data/                # pricing, credentials dashboard
├── skills/                  # Python skills เพิ่มเอง
├── dashboard/               # Dockerfile build dashboard
└── docs/                    # เอกสาร ecosystem (โฟลเดอร์นี้)
```

---

## Services ใน Docker

```mermaid
graph LR
    subgraph compose["docker compose up -d"]
        A["openclaw-bot<br/>CPU 0.5 / RAM 512MB<br/>พอร์ต 18789"]
        B["bot-dashboard<br/>พอร์ต 3000→3001"]
    end
    A -->|"healthy"| B
```

| Service | Container | พอร์ต | หน้าที่ |
|---------|-----------|-------|---------|
| `openclaw-bot` | `production-ai-bot` | 18789 | Gateway + Telegram + agent |
| `bot-dashboard` | `openclaw-monitor-ui` | 3000 | Monitor UI ([openclaw-dashboard](https://github.com/tugcantopaloglu/openclaw-dashboard)) |

---

## เอกสารรายละเอียด

เลือกอ่านตามหัวข้อที่สนใจ:

| หัวข้อ | ไฟล์ | อ่านเมื่อไหร่ |
|--------|------|---------------|
| บุคลิกและกฎบอท | [soul.md](./soul.md) | อยากเปลี่ยนโทน, ภาษา, วิธีส่งไฟล์ |
| งบประมาณและ rate limit | [heartbeat.md](./heartbeat.md) | อยากจำกัดค่าใช้จ่าย / ความถี่คำขอ |
| Gateway และ config | [gateway.md](./gateway.md) | อยากเข้าใจ `openclaw.json`, Control UI |
| Ollama และโมเดล | [ollama.md](./ollama.md) | ติดตั้งโมเดล, แชท vs สร้างรูป |
| Telegram | [telegram.md](./telegram.md) | pairing, allowlist, ส่ง media |
| Dashboard | [dashboard.md](./dashboard.md) | สิ่งที่ใช้ได้/ไม่ได้ใน Docker |
| Workspace และ scripts | [workspace.md](./workspace.md) | exports, docx, image script |
| ราคาจำลอง (Demo) | [pricing.md](./pricing.md) | ทำไม Costs แสดงตัวเลข ทั้งที่ Ollama ฟรี |
| Docker Compose | [docker.md](./docker.md) | volume, network, resource limits |
| คู่มือติดตั้งทีละขั้น | [usage-guide.md](./usage-guide.md) | เริ่มใช้งานครั้งแรก |

---

## URL และพอร์ตสำคัญ

| บริการ | URL | การเข้า |
|--------|-----|---------|
| OpenClaw Control UI | `http://localhost:18789/?token=<OPENCLAW_GATEWAY_TOKEN>` | token จาก `.env` |
| Dashboard | `http://localhost:3000` | username/password (ลงทะเบียนครั้งแรก) |
| Ollama API | `http://localhost:11434` | รันบน Mac host (ไม่ใช่ใน container) |

---

## คำสั่งเริ่มต้น

```bash
# เริ่มระบบ
docker compose up -d

# ดูสถานะ
docker compose ps

# ดู log บอท
docker logs -f production-ai-bot

# ดึงโมเดลรูปบน Mac (ครั้งแรก)
ollama pull x/flux2-klein:4b-fp8
ollama pull qwen3:8b
```

---

## สิ่งที่ควรรู้ก่อนใช้งานจริง

1. **ค่าใช้จ่ายใน Dashboard เป็นตัวเลขจำลอง** — Ollama รันบนเครื่องคุณ ไม่เสียเงิน API จริง ดู [pricing.md](./pricing.md)
2. **รูปภาพใช้ FLUX ผ่าน script** — ไม่ได้บันทึกใน session log แบบโมเดลแชท จึงอาจไม่โผล่ในแท็บ Costs
3. **SOUL.md และ HEARTBEAT.md เป็น read-only** — บอทแก้กฎตัวเองจากภายใน container ไม่ได้
4. **Dashboard บางแท็บว่างใน Docker** — เช่น Services Status, TEMP, Logs ออกแบบมาสำหรับ bare metal ดู [dashboard.md](./dashboard.md)

---

## อ้างอิงภายนอก

- [OpenClaw Documentation](https://docs.openclaw.ai/)
- [OpenClaw Docker install](https://docs.openclaw.ai/install/docker)
- [openclaw-dashboard](https://github.com/tugcantopaloglu/openclaw-dashboard)
