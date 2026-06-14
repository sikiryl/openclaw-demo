# Workspace — ไฟล์งาน Scripts และ Exports

[← กลับหน้ารวม](./README.md)

`workspace/` คือพื้นที่ทำงานของบอท — เก็บไฟล์ที่สร้าง ส่งให้ผู้ใช้ ข้อมูล pricing และ credentials ของ dashboard

Mount ใน container บอท: `/home/node/.openclaw/workspace`

---

## โครงสร้าง

```mermaid
flowchart TB
    WS["workspace/"]

    WS --> EXP["exports/<br/>ไฟล์ส่ง Telegram"]
    WS --> SCR["scripts/<br/>ollama-image, make-docx"]
    WS --> DAT["data/<br/>pricing, credentials, health"]
    WS --> SKL["skills/ (จาก ./skills)"]

    EXP --> TG["message tool"]
    SCR --> EXP
    DAT --> DASH["Dashboard"]
```

```text
workspace/
├── exports/          # ไฟล์ output ส่งผู้ใช้ (.txt, .docx, .png)
├── scripts/
│   ├── ollama-image.mjs   # สร้างรูปผ่าน Ollama
│   └── make-docx.py       # แปลง txt → docx
└── data/
    ├── model_pricing_usd_per_million.json
    ├── credentials.json   # login dashboard (สร้างอัตโนมัติ)
    ├── health-history.json
    └── audit.log
```

---

## exports/

ไฟล์ที่บอทสร้างเพื่อส่งทาง Telegram

| ประเภท | ตัวอย่างชื่อ | สร้างโดย |
|--------|--------------|----------|
| ข้อความ | `answer.txt`, `rabbit-turtle.txt` | `write` tool |
| Word | `output.docx` | `make-docx.py` |
| รูป | `image-1781369519537.png` | `ollama-image.mjs` |

ไฟล์ persist บน host แม้ restart container

---

## scripts/ollama-image.mjs

เรียก Ollama image API บน Mac:

```bash
node /home/node/.openclaw/workspace/scripts/ollama-image.mjs "a rabbit and a turtle in a race"
```

| Input | จาก env / default |
|-------|-------------------|
| Ollama URL | `OLLAMA_BASE_URL` → `host.docker.internal:11434` |
| Model | `OLLAMA_IMAGE_MODEL` → `x/flux2-klein:4b-fp8` |
| Output | `workspace/exports/image-{timestamp}.png` |

Script พิมพ์ **absolute path** ออก stdout — บอทใช้ path นี้ส่ง Telegram

ดู [ollama.md](./ollama.md)

---

## scripts/make-docx.py

สร้าง `.docx` แบบ minimal ด้วย Python stdlib (ไม่ต้องติดตั้ง `python-docx`)

```bash
python3 make-docx.py output.docx content.txt
```

ใช้ใน flow ตาม [soul.md](./soul.md):

1. `write` → `exports/content.txt`
2. `exec` → `make-docx.py`
3. `message` → ส่ง `output.docx`

---

## data/

| ไฟล์ | หน้าที่ |
|------|---------|
| `model_pricing_usd_per_million.json` | อัตรา USD จำลองสำหรับ Dashboard |
| `credentials.json` | username/password dashboard |
| `health-history.json` | ประวัติ health checks |
| `audit.log` | audit events |

รายละเอียดราคา: [pricing.md](./pricing.md)

---

## skills/

โฟลเดอร์ `skills/` ที่ root โปรเจกต์ mount เข้า `workspace/skills/` — ใส่ Python skills เพิ่มความสามารถบอท

```bash
# หลังเพิ่ม skill
docker compose restart openclaw-bot
```

---

## โฟลว์รวม: จากคำขอถึงไฟล์

```mermaid
sequenceDiagram
    participant U as ผู้ใช้
    participant B as บอท (qwen3)
    participant W as workspace
    participant O as Ollama

    U->>B: ขอเอกสาร docx
    B->>W: write content.txt
    B->>W: exec make-docx.py
    W-->>B: output.docx
    B->>U: Telegram ส่งไฟล์

    U->>B: ขอรูป
    B->>W: exec ollama-image.mjs
    W->>O: generate image
    O-->>W: PNG ใน exports/
    B->>U: Telegram ส่งรูป
```

---

## ข้อควรระวัง

- อย่าเก็บ secret ใน `exports/` — SOUL ห้ามส่งไฟล์ที่มี API key
- ลบไฟล์เก่าใน `exports/` เป็นระยะถ้าเยอะ
- `workspace` บน dashboard mount แบบ rw — ต่างจาก `.openclaw` ที่ bot ใช้เป็น state
