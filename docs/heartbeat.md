# HEARTBEAT.md — งบประมาณและการควบคุมระบบ

[← กลับหน้ารวม](./README.md)

`HEARTBEAT.md` คือไฟล์ **ควบคุมค่าใช้จ่าย ขีดจำกัดการใช้งาน และพฤติกรรมเมื่อระบบล้น** ทำงานคู่กับ [SOUL.md](./soul.md) โดย SOUL กำหนด *ว่าบอทพูดอย่างไร* ส่วน HEARTBEAT กำหนด *ว่าระบบอนุญาตและจำกัดอะไร*

ไฟล์จริง: [`../agents/planner/HEARTBEAT.md`](../agents/planner/HEARTBEAT.md) (เฉพาะ planner)

---

## บทบาทใน ecosystem

```mermaid
flowchart TB
    REQ["คำขอจากผู้ใช้"] --> HB["HEARTBEAT.md"]
    HB --> BUDGET{"งบรายวัน<br/>DAILY_BUDGET_USD"}
    HB --> TOKENS{"token ต่อคำตอบ<br/>MAX_TOKENS_PER_REPLY"}
    HB --> RATE{"rate limit<br/>MAX_REQUESTS_PER_MINUTE"}
    HB --> CH{"ช่องทาง<br/>ALLOWED_CHANNELS"}
    BUDGET -->|ผ่าน| AGENT["Agent ทำงาน"]
    TOKENS -->|ผ่าน| AGENT
    RATE -->|ผ่าน| AGENT
    CH -->|ผ่าน| AGENT
    BUDGET -->|เกิน| FALLBACK["FALLBACK_MESSAGE"]
    RATE -->|เกิน| FALLBACK
```

---

## ค่าที่ตั้งไว้ตอนนี้

| คีย์ | ค่า | ความหมาย |
|------|-----|----------|
| `DAILY_BUDGET_USD` | `1.00` | งบสูงสุดต่อวัน (USD) — ป้องกันค่าใช้จ่ายล้น |
| `MAX_TOKENS_PER_REPLY` | `200` | จำกัด token ต่อคำตอบหนึ่งครั้ง — ตอบสั้น ประหยัด |
| `MAX_REQUESTS_PER_MINUTE` | `60` | จำกัดจำนวนคำขอต่อนาที — กัน spam / flood |
| `ALLOWED_CHANNELS` | `telegram` | อนุญาตเฉพาะช่องทาง Telegram |
| `TIMEOUT_SECONDS` | `10` | ถ้ารอนานเกินนี้ถือว่าล้มเหลว |
| `FALLBACK_MESSAGE` | ข้อความภาษาอังกฤษ | ตอบเมื่อระบบล้นหรือมีปัญหาเชื่อมต่อ |

---

## ความสัมพันธ์กับ Dashboard Costs

มี **สองชั้น** ของการ “ควบคุมค่าใช้จ่าย” ในโปรเจกต์นี้:

```mermaid
flowchart LR
    subgraph realtime["ควบคุมแบบ real-time"]
        HB["HEARTBEAT.md<br/>งบรายวัน + token/reply"]
    end
    subgraph display["แสดงผลใน Dashboard"]
        PR["model_pricing_usd_per_million.json<br/>ราคาจำลอง"]
        SESS["session .jsonl<br/>บันทึก token จริง"]
    end
    HB --> BOT["บอทอาจหยุด/จำกัดก่อนเกินงบ"]
    SESS --> PR --> COSTS["แท็บ Costs"]
```

| ชั้น | ไฟล์ | ทำอะไร |
|------|------|--------|
| **ป้องกัน** | `HEARTBEAT.md` | จำกัดพฤติกรรมบอทก่อนใช้ทรัพยากรมากเกินไป |
| **แสดงผล** | `workspace/data/model_pricing_*.json` | แปลง token เป็นตัวเลข USD จำลองบน Dashboard |

> **หมายเหตุ:** Ollama รันบน Mac ไม่เสียค่า API จริง ตัวเลขใน Dashboard เป็น demo เท่านั้น — อ่าน [pricing.md](./pricing.md)

---

## ทำไม mount แบบ read-only?

```text
./agents/planner/HEARTBEAT.md → /home/node/.openclaw/workspace/planner/HEARTBEAT.md:ro
./agents/executor/HEARTBEAT.md → .../workspace/executor/HEARTBEAT.md:ro (ว่าง — ไม่รัน heartbeat)
```

บอทมี tools `write` และ `exec` แต่ **แก้ HEARTBEAT จากภายใน container ไม่ได้** เพื่อป้องกันกรณีบอทหรือ prompt injection พยายามยกเลิกงบประมาณเอง

---

## วิธีแก้ไข

```bash
nano agents/planner/HEARTBEAT.md

# รีสตาร์ทบอท
docker compose restart openclaw-bot
```

### ตัวอย่างการปรับ

| สถานการณ์ | แนะนำ |
|-----------|-------|
| อยากให้ตอบยาวขึ้น | เพิ่ม `MAX_TOKENS_PER_REPLY` เป็น 500–1000 |
| ใช้คนเดียว demo | `MAX_REQUESTS_PER_MINUTE: 60` เพียงพอ |
| เปิดช่องทางเพิ่ม | เพิ่มใน `ALLOWED_CHANNELS` (เมื่อ config channel ใน gateway) |
| โมเดลช้า (รูป/แชทยาว) | เพิ่ม `TIMEOUT_SECONDS` — ค่า 10 วินาทีอาจสั้นสำหรับ image gen |

---

## HEARTBEAT vs SOUL — ใครทำอะไร?

| | SOUL.md | HEARTBEAT.md |
|---|---------|--------------|
| กำหนด | บุคลิก, ภาษา, วิธีส่งไฟล์ | งบ, limit, timeout |
| ผู้ใช้รู้สึกว่า | “บอทพูดแบบไหน” | “บอทตอบได้เร็วแค่ไหน / ถูกจำกัดเมื่อไหร่” |
| อ่านเพิ่ม | [soul.md](./soul.md) | หน้านี้ |

---

## ทดสอบ

1. ส่งข้อความถี่ ๆ มากกว่า 60 ครั้ง/นาที → อาจได้ `FALLBACK_MESSAGE`
2. ขอคำตอบยาวมาก → ถูกตัดที่ `MAX_TOKENS_PER_REPLY`
3. ดู Dashboard แท็บ Costs ควบคู่กับ — เป็นคนละระบบกับ HEARTBEAT แต่ช่วยเห็นภาพรวมการใช้ token
