# Telegram — ช่องทางคุยกับบอท

[← กลับหน้ารวม](./README.md)

Telegram เป็นช่องทางหลักที่ผู้ใช้คุยกับบอท **@nong_kai_bot** ใน demo นี้

---

## ภาพรวม

```mermaid
flowchart LR
    USER["ผู้ใช้ Telegram"] <--> API["Telegram Bot API"]
    API <--> GW["OpenClaw Gateway"]
    GW --> AGENT["Agent + SOUL.md"]
    AGENT --> API
```

| รายการ | ค่า |
|--------|-----|
| Bot username | `@nong_kai_bot` |
| User ที่อนุญาต | `1890857377` (allowlist) |
| Token | เก็บใน `.env` → `TELEGRAM_BOT_TOKEN` |

---

## นโยบายความปลอดภัย (dmPolicy)

```json
"dmPolicy": "allowlist",
"allowFrom": ["1890857377"]
```

| โหมด | ความหมาย |
|------|----------|
| `open` | ใครก็แชทได้ (ใช้ตอน pairing ครั้งแรก) |
| `allowlist` | เฉพาะ user id ใน `allowFrom` |
| `pairing` | ต้อง approve คนใหม่ก่อน |

Demo ปัจจุบันใช้ **allowlist** — คนอื่นส่ง DM จะไม่ได้รับคำตอบ

### หา Telegram user id

1. คุยกับ [@userinfobot](https://t.me/userinfobot) หรือ
2. ดูใน log ตอนส่งข้อความครั้งแรก

---

## การส่ง Media และไฟล์

| ความสามารถ | รายละเอียด |
|------------|------------|
| รับข้อความ | ข้อความธรรมดา, คำสั่ง |
| ส่งข้อความ | ผ่าน agent ตาม SOUL |
| ส่งไฟล์ .txt / .docx | `message` + `forceDocument: true` |
| ส่งรูป PNG | `message` + path จาก exports |
| ขนาดสูงสุด | `mediaMaxMb: 50` |

โฟลว์สร้างไฟล์: [soul.md](./soul.md) → [workspace.md](./workspace.md)

---

## Tools ที่เกี่ยวกับ Telegram

จาก `openclaw.json`:

```json
"tools": { "profile": "messaging", "alsoAllow": ["write", "read", "exec"] }
```

ตัวอย่าง `message` tool สำหรับส่งไฟล์:

```text
action: send
target: 1890857377
path: workspace/exports/answer.txt
forceDocument: true
```

---

## ตั้งค่าและแก้ปัญหา

### เพิ่ม Telegram channel (ครั้งแรก)

```bash
source .env
docker compose run --rm --no-deps --entrypoint node openclaw-bot \
  dist/index.js channels add --channel telegram --token "$TELEGRAM_BOT_TOKEN"
```

### ตรวจสอบ channel

```bash
docker exec production-ai-bot node dist/index.js channels list
```

### บอทไม่ตอบ

| ตรวจ | คำสั่ง / การกระทำ |
|------|-------------------|
| Container healthy? | `docker compose ps` |
| Log error? | `docker logs -f production-ai-bot` |
| Token ถูก? | `channels list` |
| User ใน allowlist? | ตรวจ `allowFrom` ใน openclaw.json |
| คุยกับบอทจริง? | เปิด `@nong_kai_bot` ไม่ใช่ BotFather |

### pairing ครั้งแรก (ถ้าใช้ dmPolicy อื่น)

1. ตั้ง `dmPolicy: open` ชั่วคราว
2. ส่ง `/start` ให้บอทตอบ
3. เปลี่ยนกลับ `allowlist` + ใส่ user id

---

## HEARTBEAT และ Telegram

`HEARTBEAT.md` กำหนด `ALLOWED_CHANNELS: telegram` — จำกัดให้บอทรับคำขอผ่าน Telegram เท่านั้น

ดู [heartbeat.md](./heartbeat.md)

---

## คำสั่ง owner

```json
"commands": {
  "ownerAllowFrom": ["telegram:1890857377"]
}
```

เจ้าของ bot (user id นี้) อาจใช้คำสั่งพิเศษของ OpenClaw ได้ (ขึ้นกับเวอร์ชันและ config)
