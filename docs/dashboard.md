# Dashboard — ศูนย์ Monitor

[← กลับหน้ารวม](./README.md)

Dashboard คือ UI สำหรับดู session, memory, costs, live feed และสถานะ Docker — build จาก [openclaw-dashboard](https://github.com/tugcantopaloglu/openclaw-dashboard)

| รายการ | ค่า |
|--------|-----|
| URL | `http://localhost:3000` |
| Container | `openclaw-monitor-ui` |
| Image | `openclaw-dashboard:local` (build จาก `dashboard/Dockerfile`) |
| Auth | username + password (ลงทะเบียนครั้งแรก) |

> **ไม่ใช่** `?key=` แบบ ClawBridge เก่า — ดู [usage-guide.md](./usage-guide.md) สำหรับขั้นตอนติดตั้ง

---

## แหล่งข้อมูลของ Dashboard

```mermaid
flowchart TB
    DASH["openclaw-monitor-ui :3000"]

    DASH --> OC[".openclaw/<br/>sessions, config"]
    DASH --> WS["workspace/<br/>data, SOUL, HEARTBEAT"]
    DASH --> SOCK["/var/run/docker.sock<br/>แท็บ Docker"]

    OC --> LF["Live Feed"]
    OC --> COST["Costs"]
    WS --> MEM["Memory"]
    WS --> CRED["credentials.json"]
    SOCK --> DOCK["Containers"]
```

| Volume mount | โหมด | ใช้ทำอะไร |
|--------------|------|-----------|
| `./.openclaw` → `/home/node/.openclaw` | ro | อ่าน session `.jsonl` (planner + executor) |
| `./workspace` → `/app/workspace` | rw | pricing, credentials, health |
| `./SOUL.md`, `./HEARTBEAT.md` | ro | แสดง persona / heartbeat |
| `docker.sock` | ro | รายการ container |

---

## แท็บที่ใช้งานได้ดีใน Docker

| แท็บ | สถานะ | หมายเหตุ |
|------|--------|----------|
| **Sessions** | ใช้ได้ | อ่านจาก `.openclaw/agents/{planner,executor}/sessions/` |
| **Costs** | ใช้ได้ | ใช้ `model_pricing_*.json` + token ใน session |
| **Memory** | ใช้ได้ | อ่าน workspace |
| **Live Feed** | ใช้ได้ | กดปุ่ม **Start** เองเพื่อ stream |
| **Docker** | ใช้ได้ | ต้องมี `group_add: DOCKER_GID` + `jq` ใน image |

---

## แท็บที่มักว่างหรือไม่ตรงใน Docker

```mermaid
flowchart LR
    subgraph works["ทำงานใน Docker"]
        A["Sessions"]
        B["Costs"]
        C["Docker tab"]
        D["Live Feed"]
    end

    subgraph limited["จำกัด / ว่าง"]
        E["Services Status"]
        F["TEMP"]
        G["Logs"]
        H["Rate Limits Claude/Gemini"]
    end

    E --> R1["เช็ค systemd/launchctl<br/>ไม่ใช่ container"]
    F --> R2["ไม่มี thermal sensor<br/>ใน Alpine"]
    G --> R3["ต้องการ journalctl<br/>บน host"]
    H --> R4["script scrape ไม่มี<br/>ใน image demo"]
```

| แท็บ | ทำไมไม่แสดง |
|------|-------------|
| **Services Status** | ออกแบบเช็ค `systemd` / `launchctl` บน Linux/macOS host ไม่ใช่ Docker health |
| **TEMP** | Container ไม่มี sensor อุณหภูมิ |
| **Logs** | ต้องการ `journalctl` — log จริงอยู่ที่ `docker logs production-ai-bot` |
| **Rate Limits** (บน) | script สำหรับ Claude/Gemini ไม่ได้ติดตั้ง |
| **การ์ดล่าง Opus/Sonnet** | อาจแสดงข้อมูล Ollama session แต่ label เป็นชื่อ cloud model |

นี่เป็น **ข้อจำกัดของ environment** ไม่ใช่ bug ของบอท

---

## การตั้งค่า Docker tab

ใน `docker-compose.yaml`:

```yaml
group_add:
  - "${DOCKER_GID:-991}"
volumes:
  - /var/run/docker.sock:/var/run/docker.sock:ro
```

หา GID ของ docker group บน Mac/Linux:

```bash
stat -f '%g' /var/run/docker.sock   # macOS
# หรือ
getent group docker | cut -d: -f3    # Linux
```

ใส่ใน `.env`: `DOCKER_GID=991` (ตัวอย่าง)

`dashboard/Dockerfile` ติดตั้ง `docker-cli` และ `jq` เพิ่มจาก image base

---

## Credentials

Dashboard เก็บ login ที่:

```text
workspace/data/credentials.json
```

โฟลเดอร์ `workspace` mount แบบ **เขียนได้** เพราะเหตุนี้ (ต่างจาก `.openclaw` ที่ dashboard อ่านอย่างเดียว)

---

## Build และ restart

```bash
# build image ใหม่หลังแก้ Dockerfile
docker compose build bot-dashboard
docker compose up -d bot-dashboard
```

---

## ลิงก์ที่เกี่ยวข้อง

- [pricing.md](./pricing.md) — แท็บ Costs
- [gateway.md](./gateway.md) — session logs
- [docker.md](./docker.md) — compose ทั้ง stack
