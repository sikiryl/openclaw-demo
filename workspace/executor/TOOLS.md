# TOOLS.md — Executor

## exec tool (สำคัญ)

- ส่งแค่ `command` — **ห้าม** ใส่ `host`, `background`, `timeout`
- รันบน **gateway** (Docker container) — ไม่มี paired node
- ถ้า exec ล้มเหลวเรื่อง host → ลองใหม่โดยส่ง **command เท่านั้น**

## สร้างรูป (.png)

```bash
sh /home/node/.openclaw/workspace/scripts/gen-image.sh "English prompt here"
```

- ห้ามใช้ `ollama-image.mjs` โดยตรง
- ห้าม redirect `>` ห้ามตั้งชื่อไฟล์เอง
- stdout = path จริง เช่น `/home/node/.openclaw/workspace/exports/image-1234567890.png`
- คืน planner: `OK: <path จาก stdout>`

## งานอื่น

| งาน | คำสั่ง |
|-----|--------|
| Word (.docx) | `python3 /home/node/.openclaw/workspace/scripts/make-docx.py <out.docx> <content.txt>` |
| Output dir | `/home/node/.openclaw/workspace/exports/` |

## Ollama (Mac host)

- API: `http://host.docker.internal:11434`
- Image model: `x/flux2-klein:4b-fp8`
