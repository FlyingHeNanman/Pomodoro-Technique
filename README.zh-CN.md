# 🍅 番茄工作法

[English](README.md) | [**简体中文**](README.zh-CN.md)

> 一个极简、零依赖的番茄工作法 Web 应用 —— **单个 HTML 文件**，无需构建，离线可用。内置任务管理、多通道提醒、localStorage 持久化，并带有 nginx **Basic Auth** 访问保护，可打包成容器部署到你自己的服务器上，仅供个人使用。

![License](https://img.shields.io/badge/license-Apache--2.0-red) ![Stack](https://img.shields.io/badge/stack-100%25%20%E7%BA%AF%E5%89%8D%E7%AB%AF-orange) ![Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen) ![Bundle](https://img.shields.io/badge/single%20file-index.html-blue)

---

## ✨ 功能一览

| | |
|---|---|
| ⏱️ **三阶段计时** | 专注 25 分钟 · 短休息 5 分钟 · 长休息 15 分钟（均可自定义） |
| 🔄 **自动流转** | 专注 → 短休 → 专注 … 每完成 **4 个** 番茄 → 长休 → 回到专注 |
| ▶️ **完整控制** | 开始 / 暂停 / 重置 / 跳过 · 支持 `空格` 快捷键 |
| 🔔 **三合一提醒** | 声音（Web Audio）+ 桌面通知 + 页面闪烁 |
| ✅ **今日任务** | 添加 / 删除 / 绑定当前番茄 / 勾选完成 —— 每个任务独立统计 🍅 数 |
| ⚙️ **设置** | 自定义各阶段时长、长休间隔、是否自动开始下一阶段 |
| 💾 **持久化** | 设置、任务、今日番茄数与进行中的计时，刷新页面不丢失 |
| 🔐 **访问保护** | nginx Basic Auth —— 不输入密码连页面都拿不到 |
| 📦 **零依赖** | 单文件、无构建、离线可用、双击即开 |

---

## 🚀 本地使用（无需部署）

无需构建、无需安装，直接打开文件即可：

```bash
# 方式一：双击 index.html
# 方式二：用任意静态服务器托管
python3 -m http.server 8000
# 然后访问 http://localhost:8000
```

> 本地使用**没有密码保护** —— Basic Auth 由服务器层强制（见下文）。

---

## 🐳 容器化部署

镜像内置 nginx + Basic Auth，部署后默认受密码保护。

### 方式一：构建时写入凭据（简单）

```bash
docker build \
  --build-arg AUTH_USER=你的用户名 \
  --build-arg AUTH_PASS=你的密码 \
  -t pomodoro:latest .

docker run -d --name pomodoro --restart unless-stopped -p 8080:80 pomodoro:latest
```

访问 `http://服务器IP:8080`，浏览器会弹出密码框。

> ⚠️ 密码含 shell 特殊字符（`$`、`!`、空格）时请加引号。密码哈希会留在镜像层中，个人服务器使用可接受。

### 方式二：运行时挂载 htpasswd（推荐，密码不进镜像）

```bash
# 1. 生成 htpasswd 文件（任选一台有 Docker 的机器）
docker run --rm httpd:2.4-alpine htpasswd -bnB 你的用户名 你的密码 > htpasswd

# 2. 构建镜像（构建时凭据会被挂载文件覆盖，用默认值即可）
docker build -t pomodoro:latest .

# 3. 运行并只读挂载 htpasswd
docker run -d --name pomodoro --restart unless-stopped \
  -p 8080:80 \
  -v "$(pwd)/htpasswd:/etc/nginx/.htpasswd:ro" \
  pomodoro:latest
```

**修改密码** —— 重新生成文件并重启容器：

```bash
docker run --rm httpd:2.4-alpine htpasswd -bnB 新用户名 新密码 > htpasswd
docker restart pomodoro
```

### 放行端口

在云服务器安全组中放行 `8080` 端口（入方向），或用 nginx/Caddy 反代到 80/443 隐藏端口。

---

## 📁 项目结构

| 文件 | 说明 |
|---|---|
| `index.html` | 应用本体（内联 CSS/JS，零依赖） |
| `nginx.conf` | nginx 站点配置：Basic Auth + 安全响应头 |
| `Dockerfile` | `nginx:alpine` 镜像，构建时生成 `htpasswd` |
| `.dockerignore` | 构建上下文排除项 |
| `README.md` / `README.zh-CN.md` | 文档（英文 / 简体中文） |
| `LICENSE` | Apache-2.0 |

---

## 🎮 使用说明

- **计时器** —— 点 `开始` 启动当前阶段；环形进度显示剩余时间；阶段徽章标明「专注 / 短休息 / 长休息」；圆点显示距长休还剩几个番茄。
- **任务** —— 输入任务后回车添加。**点击任务**即可绑定为当前番茄（完成后该任务 +1 🍅）。用 `☐` 标记完成，`✕` 删除。
- **设置**（右上角 ⚙️）—— 自定义专注 / 短休 / 长休时长、长休间隔、是否自动开始下一阶段。
- **快捷键** —— `空格` 开始/暂停计时（设置弹窗打开或输入框聚焦时不响应）。

---

## 🔒 安全说明

1. **Basic Auth 未加密传输**：不配 TLS 时密码是明文传输的，公网部署**务必启用 HTTPS** —— 如 Caddy 自动签发证书，或阿里云免费 SSL + nginx 443。
2. **桌面通知需要 HTTPS**（或 localhost）：HTTP 下会自动降级为「声音 + 页面闪烁」，应用功能不受影响。
3. **无暴力破解防护**：本应用为单用户个人服务设计。若公网暴露，建议配合 `fail2ban`，或通过安全组 / 防火墙把端口限制为仅你自己的来源 IP。
4. **数据存于浏览器 localStorage**：清缓存或换设备会丢失任务与统计，适合个人轻量使用。

---

## ⚙️ 技术细节

- **基于时间戳计时** —— 剩余时间由 `state.endTime` 反推，后台标签页被浏览器限流也不会漂移。
- **localStorage 键名** —— `pomo_settings` 与 `pomo_state`（保留 `pomo_` 前缀）。
- **跨天重置** —— 新的一天自动重置今日番茄计数（任务列表保留）。
- **跳过 ≠ 完成** —— 跳过专注阶段不计番茄。
- **纯客户端** —— 应用内**不含任何密码或鉴权逻辑**；防护由服务器层 nginx 强制，看源码也无法绕过。

---

## 📄 开源协议

[Apache-2.0](LICENSE) © FlyingHeNanman
