# 🍅 Pomodoro Technique

[**English**](README.md) | [简体中文](README.zh-CN.md)

> A minimal, dependency-free Pomodoro timer web app — a **single HTML file**, zero build step, works offline. Includes task management, multi-channel reminders, localStorage persistence, and nginx **Basic Auth** protection, ready to be containerized and deployed on your own server for personal use.

![License](https://img.shields.io/badge/license-Apache--2.0-red) ![Stack](https://img.shields.io/badge/stack-100%25%20Vanilla%20JS-orange) ![Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen) ![Bundle](https://img.shields.io/badge/single%20file-index.html-blue)

---

## ✨ Features

| | |
|---|---|
| ⏱️ **Three-phase timer** | Focus 25 min · Short break 5 min · Long break 15 min (all customizable) |
| 🔄 **Automatic cycle** | Focus → short break → focus … → long break after every **4 pomodoros** → back to focus |
| ▶️ **Full control** | Start / Pause / Reset / Skip · `Space` bar shortcut |
| 🔔 **Multi-channel reminders** | Sound (Web Audio) + desktop notifications + on-screen flash |
| ✅ **Today's tasks** | Add / delete / bind to the current pomodoro / mark complete — each task tracks its own 🍅 count |
| ⚙️ **Settings** | Custom durations, long-break interval, auto-start next phase |
| 💾 **Persistence** | Settings, tasks, today's count and the in-flight timer all survive a page refresh |
| 🔐 **Access protection** | nginx Basic Auth — nothing is served without the password |
| 📦 **Zero dependencies** | Single file, no build step, works offline, double-click to run |

---

## 🚀 Quick Start (local)

No build, no install — just open the file:

```bash
# Option 1: double-click index.html
# Option 2: serve it with any static server
python3 -m http.server 8000
# then open http://localhost:8000
```

> Local usage has **no password protection** — Basic Auth is enforced by the server (see below).

---

## 🐳 Docker Deployment

The image bundles nginx with Basic Auth, so your deployed instance is protected by default.

### Option A — credentials baked in at build time (simple)

```bash
docker build \
  --build-arg AUTH_USER=your_user \
  --build-arg AUTH_PASS=your_pass \
  -t pomodoro:latest .

docker run -d --name pomodoro --restart unless-stopped -p 8080:80 pomodoro:latest
```

Open `http://<server-ip>:8080` — the browser will prompt for the password.

> ⚠️ Quote the credentials if they contain shell-special characters (`$`, `!`, spaces). The password hash stays inside the image layer — acceptable for a personal server.

### Option B — mount htpasswd at runtime (recommended, password not in the image)

```bash
# 1. Generate an htpasswd file (on any machine with Docker)
docker run --rm httpd:2.4-alpine htpasswd -bnB your_user your_pass > htpasswd

# 2. Build the image (build-time credentials are irrelevant; the mount overrides them)
docker build -t pomodoro:latest .

# 3. Run with the htpasswd mounted read-only
docker run -d --name pomodoro --restart unless-stopped \
  -p 8080:80 \
  -v "$(pwd)/htpasswd:/etc/nginx/.htpasswd:ro" \
  pomodoro:latest
```

**Changing the password** — regenerate the file and restart:

```bash
docker run --rm httpd:2.4-alpine htpasswd -bnB new_user new_pass > htpasswd
docker restart pomodoro
```

### Firewall

Open port `8080` (inbound) in your cloud security group, or hide it behind an nginx/Caddy reverse proxy on 80/443.

---

## 📁 Project Structure

| File | Purpose |
|---|---|
| `index.html` | The entire application (inline CSS/JS, zero dependencies) |
| `nginx.conf` | nginx site config: Basic Auth + security response headers |
| `Dockerfile` | `nginx:alpine` image; generates `htpasswd` at build time |
| `.dockerignore` | Build-context exclusions |
| `README.md` / `README.zh-CN.md` | Documentation (EN / 简体中文) |
| `LICENSE` | Apache-2.0 |

---

## 🎮 Usage

- **Timer** — `Start` begins the current phase; the ring shows progress; the phase badge indicates *Focus / Short break / Long break*; cycle dots show how many pomodoros remain until the long break.
- **Tasks** — type a task and press `Enter` to add it. **Click a task** to bind it to the current pomodoro (it gets a 🍅 when you finish). Use `☐` to mark it complete and `✕` to delete it.
- **Settings** (⚙️ top-right) — customize focus / short / long durations, the long-break interval, and whether the next phase starts automatically.
- **Shortcut** — `Space` starts/pauses the timer (ignored while the settings dialog is open or an input is focused).

---

## 🔒 Security Notes

1. **Basic Auth transmits credentials in plaintext** without TLS. For public deployments, **enable HTTPS** — e.g. Caddy with automatic certificates, or Alibaba Cloud free SSL + nginx on 443.
2. **Desktop notifications require HTTPS** (or `localhost`). Over plain HTTP they degrade gracefully to sound + on-screen flash — the app keeps working.
3. **No brute-force protection** — this is a single-user personal service. If you expose it publicly, consider `fail2ban` or restrict the port to your own source IP via the security group / firewall.
4. **Data lives in the browser's localStorage** — clearing cache or switching devices loses tasks and stats. Suitable for light personal use.

---

## ⚙️ Technical Details

- **Timestamp-based timing** — the timer derives the remaining seconds from `state.endTime`, so background-tab throttling never makes it drift.
- **localStorage keys** — `pomo_settings` and `pomo_state` (reserved `pomo_` prefix).
- **Daily reset** — today's pomodoro counts reset on a new day (the task list is kept).
- **Skip ≠ completed** — skipping a focus phase does not count a pomodoro.
- **Fully client-side** — the app contains **no password or auth logic**; protection is enforced by nginx at the server, where it cannot be bypassed by reading the page source.

---

## 📄 License

[Apache-2.0](LICENSE) © FlyingHeNanman
