# Ollama — โมเดล AI บน Mac

[← กลับหน้ารวม](./README.md)

โปรเจกต์นี้ใช้ **Ollama รันบน Mac host** แทน cloud API — ไม่เสียค่า token จริง แต่ต้องมี RAM และติดตั้งโมเดลเอง

Container บอทเข้าถึง Ollama ผ่าน `host.docker.internal:11434`

---

## สถาปัตยกรรม

```mermaid
flowchart LR
    subgraph docker["Docker: production-ai-bot"]
        GW["OpenClaw Gateway"]
        SCRIPT["ollama-image.mjs"]
    end

    subgraph mac["Mac Host"]
        OLL["Ollama :11434"]
        QWEN["qwen3:8b"]
        FLUX["x/flux2-klein:4b-fp8"]
    end

    GW -->|"แชท / tools"| OLL
    OLL --> QWEN
    SCRIPT -->|"POST /api/generate"| OLL
    OLL --> FLUX
```

---

## โมเดลที่ใช้

| โมเดล | บทบาท | เรียกจากไหน |
|-------|--------|-------------|
| `qwen3:8b` | แชท, วางแผน, เรียก tools | OpenClaw agent โดยตรง |
| `x/flux2-klein:4b-fp8` | สร้างรูป PNG | `workspace/scripts/ollama-image.mjs` |

### ทำไมรูปไม่ใช้ tool image_generate?

Ollama image model ทำงานผ่าน API `/api/generate` ที่คืน base64 — OpenClaw ใน demo นี้ใช้ **exec script** แทน เพราะ:

- ควบคุม output path ได้ (`workspace/exports/`)
- ใช้ `OLLAMA_IMAGE_MODEL` จาก env ได้
- บอทส่งไฟล์กลับ Telegram ด้วย `message` tool ตาม [SOUL.md](./soul.md)

---

## ติดตั้งโมเดลบน Mac

```bash
# โมเดลแชท (จำเป็น)
ollama pull qwen3:8b

# โมเดลสร้างรูป (ถ้าต้องการส่งรูปทาง Telegram)
ollama pull x/flux2-klein:4b-fp8

# ตรวจว่ารันอยู่
ollama list
curl -s http://localhost:11434/api/tags | head
```

---

## โฟลว์สร้างรูป (ละเอียด)

```mermaid
sequenceDiagram
    participant U as ผู้ใช้
    participant Q as qwen3:8b
    participant S as ollama-image.mjs
    participant O as Ollama flux2-klein
    participant E as workspace/exports

    U->>Q: "วาดรูปกระต่ายกับเต่า"
    Q->>S: exec + prompt EN
    S->>O: POST /api/generate
    O-->>S: base64 PNG
    S->>E: image-{timestamp}.png
    S-->>Q: พิมพ์ path
    Q->>U: message ส่งรูป Telegram
```

เวลาสร้างรูปมักใช้ **30–60 วินาที** ขึ้นกับ Mac (M1 Max ในโปรเจกต์นี้)

---

## Environment variables

| ตัวแปร | Default | ความหมาย |
|--------|---------|----------|
| `OLLAMA_BASE_URL` | `http://host.docker.internal:11434` | URL จากใน container |
| `OLLAMA_MODEL` | `qwen3:8b` | โมเดลแชท |
| `OLLAMA_IMAGE_MODEL` | `x/flux2-klein:4b-fp8` | โมเดลรูปใน script |
| `OLLAMA_API_KEY` | `ollama-local` | placeholder สำหรับ OpenClaw auth profile |

---

## การแก้ปัญหา

| อาการ | สาเหตุที่พบบ่อย | วิธีแก้ |
|-------|-----------------|---------|
| บอทตอบช้ามาก | โมเดลใหญ่ / cold start | รอครั้งแรก หรือลดขนาดโมเดล |
| image script ล้มเหลว | ยังไม่ pull flux | `ollama pull x/flux2-klein:4b-fp8` |
| connection refused | Ollama ไม่รัน | เปิด Ollama app หรือ `ollama serve` |
| context overflow | ข้อความยาวเกิน window | เริ่ม session ใหม่ หรือใช้โมเดล context ใหญ่ขึ้น |

### ทดสอบจากใน container

```bash
docker exec production-ai-bot sh -c \
  'wget -qO- http://host.docker.internal:11434/api/tags 2>/dev/null | head -c 200'
```

---

## โมเดลที่เคยทดลอง

| โมเดล | หมายเหตุ |
|-------|----------|
| `gemma2:2b` | เล็กแต่ context overflow บ่อย — เลิกใช้ |
| `qwen3:8b` | สมดุลดีสำหรับ demo ปัจจุบัน |

ราคาใน Dashboard ยังมี entry ของโมเดลเก่าไว้ใน [pricing.md](./pricing.md)

---

## ลิงก์ที่เกี่ยวข้อง

- [gateway.md](./gateway.md) — config provider ใน `openclaw.json`
- [workspace.md](./workspace.md) — script `ollama-image.mjs`
- [pricing.md](./pricing.md) — ทำไม Costs อาจไม่แสดง FLUX
