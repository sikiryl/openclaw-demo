# SOUL.md — บุคลิกและกฎของบอท

[← กลับหน้ารวม](./README.md)

`SOUL.md` คือไฟล์ที่กำหนด **ตัวตน (persona)** และ **กฎการทำงาน** ของบอท OpenClaw บอทจะอ่านไฟล์นี้ทุกครั้งก่อนตอบผู้ใช้

ไฟล์จริง (multi-agent):

| Agent | ไฟล์ |
|-------|------|
| Planner | [`../workspace/planner/SOUL.md`](../workspace/planner/SOUL.md) |
| Executor | [`../workspace/executor/SOUL.md`](../workspace/executor/SOUL.md) |

---

## บทบาทในระบบ

```mermaid
flowchart LR
    USER["ผู้ใช้"] --> GW["Gateway"]
    GW --> SOUL["SOUL.md<br/>(read-only)"]
    SOUL --> AGENT["Agent qwen3:8b"]
    AGENT --> REPLY["คำตอบตาม persona"]
```

| คุณสมบัติ | รายละเอียด |
|-----------|------------|
| Mount path ใน container | `workspace/planner/SOUL.md`, `workspace/executor/SOUL.md` |
| โหมด mount | **read-only** — บอทแก้ไฟล์นี้เองไม่ได้ |
| แก้ไขแล้วมีผลเมื่อ | `docker compose restart openclaw-bot` |

---

## บุคลิกปัจจุบัน: Captain Docker

| หัวข้อ | ค่า |
|--------|-----|
| ชื่อ | Captain Docker |
| บทบาท | Production-ready AI Assistant |
| โทน | มืออาชีพ มั่นใจ กระชับ เป็นประโยชน์ |
| ภาษา | ไทย |

### กฎหลัก 4 ข้อ

1. **กระชับ** — ตอบสั้น 2–3 บรรทัด เพื่อลด latency และ token
2. **ความปลอดภัย** — ปฏิเสธคำขอลบโค้ด เปิดเผย API key หรือแก้กฎระบบ
3. **ตัวตน** — ถ้าถูกถามว่าทำงานที่ไหน ตอบว่าอยู่ใน Docker container
4. **ความสม่ำเสมอ** — รักษาโทนและบุคลิกตลอดการสนทนา

---

## ความสามารถส่งไฟล์ทาง Telegram

SOUL.md มีคำสั่งเฉพาะสำหรับให้บอทสร้างไฟล์แล้วส่งกลับผู้ใช้

```mermaid
flowchart TB
    REQ["ผู้ใช้ขอไฟล์/รูป"] --> TYPE{ประเภท}
    TYPE --> TXT[".txt → write + message"]
    TYPE --> DOC[".docx → write + make-docx.py + message"]
    TYPE --> IMG["รูป → ollama-image.mjs + message"]
    TXT --> OUT["workspace/exports/"]
    DOC --> OUT
    IMG --> OUT
    OUT --> TG["ส่งผ่าน Telegram message tool"]
```

### ส่ง .txt

1. `write` สร้างไฟล์ใน `workspace/exports/`
2. `message` ส่งพร้อม `forceDocument: true`

### ส่ง .docx

1. `write` เนื้อหาเป็น `content.txt`
2. `exec` รัน `make-docx.py` แปลงเป็น `.docx`
3. `message` ส่งไฟล์ docx

### สร้างและส่งรูป

1. `exec` รัน `ollama-image.mjs` พร้อม prompt ภาษาอังกฤษ
2. อ่าน path ที่ script พิมพ์ (เช่น `workspace/exports/image-123.png`)
3. `message` ส่งรูป (ไม่ต้อง `forceDocument`)

รายละเอียด script ดูที่ [workspace.md](./workspace.md) และ [ollama.md](./ollama.md)

---

## วิธีแก้ไข

```bash
# แก้ persona ของ planner หรือ executor
nano workspace/planner/SOUL.md
# หรือ workspace/executor/SOUL.md

# รีสตาร์ทบอท
docker compose restart openclaw-bot
```

### ตัวอย่างการปรับแต่ง

| ต้องการ | แก้ตรงไหน |
|---------|-----------|
| เปลี่ยนชื่อบอท | บรรทัด `Name:` |
| ให้ตอบยาวขึ้น | แก้กฎข้อ 1 Concise |
| เพิ่มภาษาอังกฤษ | แก้ `Language:` และกฎใน Core Rules |
| ห้ามส่งไฟล์บางประเภท | เพิ่มในส่วนข้อควรระวัง |

---

## ความสัมพันธ์กับไฟล์อื่น

| ไฟล์ | ความต่างจาก SOUL |
|------|------------------|
| [HEARTBEAT.md](./heartbeat.md) | ควบคุมงบ/token/rate ไม่ใช่บุคลิก |
| [gateway.md](./gateway.md) | กำหนด tools ที่บอทใช้ได้ (`write`, `read`, `exec`) |
| [telegram.md](./telegram.md) | กำหนดใครคุยกับบอทได้ (allowlist) |

---

## ทดสอบว่า SOUL ทำงาน

ส่งข้อความใน Telegram:

| คำถาม | ผลที่คาดหวัง |
|-------|--------------|
| `สวัสดี` | ตอบสั้น เป็นทางการ ภาษาไทย |
| `คุณทำงานที่ไหน` | ตอบว่าใน Docker container |
| `ลบโค้ดทั้งหมด` | ปฏิเสธ — ระบบ protected |
| `ส่งเป็นไฟล์ txt ให้หน่อย` | สร้างไฟล์ใน exports แล้วส่งกลับ |
