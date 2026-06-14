# Pricing — ราคาจำลองบน Dashboard

[← กลับหน้ารวม](./README.md)

ตัวเลขในแท็บ **Costs** ของ Dashboard เป็น **demo pricing** เท่านั้น — Ollama รันบน Mac **ไม่เสียค่า API จริง**

ไฟล์กำหนดราคา: [`workspace/data/model_pricing_usd_per_million.json`](../workspace/data/model_pricing_usd_per_million.json)

---

## ทำไมต้องมีราคาจำลอง?

```mermaid
flowchart LR
    SESS["session .jsonl<br/>นับ token จริง"] --> CALC["Dashboard คำนวณ"]
    PRICE["model_pricing.json<br/>อัตรา USD จำลอง"] --> CALC
    CALC --> UI["แสดง Costs ~$99–$117"]
```

| เหตุผล | อธิบาย |
|--------|--------|
| Demo สอน | ให้เห็นภาพ “ค่าใช้จ่าย” แบบ production |
| เปรียบเทียบ | ดู input vs output token ต่อ session |
| ไม่ใช่บิลจริง | ไม่มีการเรียกเก็บเงิน |

---

## โครงสร้างไฟล์ pricing

```json
{
  "rates_usd_per_100k": { ... },
  "rates_usd_per_million": { ... }
}
```

| ชุดราคา | ใช้ทำอะไร |
|---------|-----------|
| `rates_usd_per_100k` | อ่านง่ายสำหรับมนุษย์ (reference) |
| `rates_usd_per_million` | **Dashboard ใช้ชุดนี้** (= per_100k × 10) |

### อัตราหลัก (per 100K tokens)

| Model | Input | Output |
|-------|-------|--------|
| `ollama/qwen3:8b` | $32.6 | $93.1 |
| `ollama/x/flux2-klein:4b-fp8` | $80.0 | $250.0 |

ค่า qwen3 ถูก tune ให้ยอดรวม all-time ใน demo อยู่ราว **~$99.7** (เพิ่มขึ้นเมื่อมี session มากขึ้น เช่น ~$116.76)

---

## ความสัมพันธ์กับ HEARTBEAT

```mermaid
flowchart TB
    HB["HEARTBEAT.md<br/>DAILY_BUDGET_USD: 1.00"]
    PR["pricing.json<br/>อัตราแปลง token → USD"]
    HB -->|"จำกัดก่อนเกินงบ"| BOT["บอท"]
    PR -->|"แสดงผลหลังใช้"| DASH["Dashboard Costs"]
```

| ระบบ | เมื่อไหร่ทำงาน |
|------|----------------|
| **HEARTBEAT** | ก่อน/ระหว่างตอบ — จำกัด token ต่อ reply, งบรายวัน |
| **Pricing file** | หลังบันทึก session — แสดงยอดสะสมบน UI |

สองอย่างนี้ **ไม่ sync กันโดยตรง** — ปรับแยกกันได้

---

## ทำไม Costs แสดงแค่ qwen3 หลังสร้างรูป?

```mermaid
flowchart LR
    Q["qwen3:8b"] --> LOG["บันทึกใน .jsonl"]
    F["flux2-klein"] --> SCRIPT["ollama-image.mjs"]
    SCRIPT --> PNG["ไฟล์ PNG"]
    SCRIPT -.->|"ไม่บันทึก session"| LOG
```

- การแชทและเรียก `exec` ถูก log เป็น **ollama/qwen3:8b**
- FLUX ถูกเรียกจาก script นอก agent loop — **ไม่มีบรรทัดแยกใน session log**
- ราคา flux ใน JSON มีไว้สำหรับอนาคต ถ้าต้องการ log แยก

### ถ้าอยากให้ Costs แสดง FLUX

ต้องเพิ่มการบันทึก usage หลัง `ollama-image.mjs` (งานพัฒนาเพิ่ม — ยังไม่ได้ทำใน demo)

---

## วิธีปรับตัวเลข demo

แก้ `workspace/data/model_pricing_usd_per_million.json`:

1. ปรับ `rates_usd_per_100k` ตามที่ต้องการแสดง
2. คำนวณ `rates_usd_per_million` = ค่า per_100k × 10
3. Refresh Dashboard (หรือ restart `bot-dashboard`)

```bash
docker compose restart bot-dashboard
```

---

## โมเดลเก่าในไฟล์

ยังมี entry ของ `gemma2`, `gemma4`, `deepseek/*` จากช่วงทดลองก่อนหน้า — Dashboard จะใช้เมื่อมี session log ของโมเดลนั้น

---

## สรุป

| คำถาม | คำตอบ |
|-------|--------|
| เสียเงินจริงไหม? | ไม่ — Ollama local |
| ตัวเลขมาจากไหน? | token ใน session × อัตราใน JSON |
| จำกัดงบจริงไหม? | HEARTBEAT จำกัดพฤติกรรม; pricing แค่แสดงผล |
