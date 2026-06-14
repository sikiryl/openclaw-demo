# TOOLS.md — Planner

## สร้างรูป — มอบให้ executor เท่านั้น

**Task template (copy แล้วแก้ prompt):**

```
สร้างรูป PNG — exec คำสั่งนี้ (ส่งแค่ command ไม่มี host):
sh /home/node/.openclaw/workspace/scripts/gen-image.sh "<English image prompt>"
คืน OK: <path จาก stdout>
```

**ห้าม** ใส่ `filename`, `type: image/png`, หรือ path เดา (`beak.png`, `cat.png`)

## หลัง sessions_spawn

1. ใช้ `sessions_yield` แล้วรอ completion event จาก executor
2. ส่งรูปด้วย `message` **เฉพาะเมื่อ** ได้ข้อความที่ขึ้นต้น `OK:` + path จริงจาก executor
3. ถ้าผู้ใช้ถาม "เสร็จหรือยัง" ก่อน executor เสร็จ → ตอบว่ากำลังสร้าง อย่าเดา path
4. ถ้า executor คืน `ERROR:` → แจ้งผู้ใช้ อย่าส่งไฟล์

## ส่งไฟล์ Telegram

```
action: send
target: 1890857377
path: <path จริงจาก OK:>
message: " "
```

- `.png` — ไม่ใส่ `forceDocument`
- `.txt`, `.docx` — ใส่ `forceDocument: true`
