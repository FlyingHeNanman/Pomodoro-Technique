# AGENTS.md

本文件为 AI 编码代理（及任何协作者）提供在本仓库工作的约定与背景信息。**修改代码前请先阅读本文件与 `README.md`。**

## 项目概述

番茄工作法（Pomodoro Technique）个人 Web 应用：单文件纯前端番茄钟，带任务管理、自定义设置、localStorage 持久化，并通过 nginx Basic Auth 提供访问保护。用途是打包成 Docker 容器部署在个人阿里云服务器上，仅对部署者自己提供服务。

## 技术栈与硬性约束

- **纯前端单文件**：所有 HTML/CSS/JS 内联在 `index.html`，**零依赖、无构建步骤**。禁止引入框架、打包器、CDN 脚本或 npm 包。
- **UI 文案为中文**：界面、提示、通知均为简体中文，新功能保持一致。
- **浏览器兼容**：使用 ES5 风格（`var` + 函数声明）+ 少量现代 API（`Array.prototype.find`、`Object.assign`、`padStart`、`classList`、`Notification`、Web Audio）。保持轻量即可，无需降级到 ES5 语法。
- **无后端**：鉴权在 nginx 层（Basic Auth）完成，页面代码内**不包含任何密码或鉴权逻辑**。

## 目录结构

```
├── index.html      # 应用本体（唯一源码，内联 CSS/JS）
├── nginx.conf      # nginx 站点配置：Basic Auth + 安全响应头
├── entrypoint.sh   # 容器入口：校验 AUTH_USER/AUTH_PASS 环境变量并生成 htpasswd
├── Dockerfile      # 镜像：nginx:alpine + entrypoint，凭据运行时以环境变量传入
├── .dockerignore   # 构建上下文排除
├── .gitattributes  # *.sh 强制 LF 行尾
├── README.md       # 功能说明 + 部署指南（英文，默认入口）
├── README.zh-CN.md # 功能说明 + 部署指南（简体中文版）
├── AGENTS.md       # 本文件
├── LICENSE         # Apache-2.0
└── .gitignore
```

## 常用命令

```bash
# 本地预览（无需构建）
# 直接双击 index.html 或：
python -m http.server 8000   # 然后在浏览器打开 http://localhost:8000

# JS 语法校验（提取内联 <script> 后交给 node 检查）
# 例（PowerShell）：
#   $h = Get-Content -Raw index.html
#   if ($h -match '(?s)<script>(.*?)</script>') { Set-Content tmp.js $matches[1]; node --check tmp.js }

# 构建 / 运行容器（详见 README.md，凭据在启动时以环境变量传入）
docker build -t pomodoro:latest .
docker run -d --name pomodoro --restart unless-stopped -p 8080:80 \
  -e AUTH_USER=<user> -e AUTH_PASS=<pass> pomodoro:latest
```

## 核心实现细节（修改前必读）

### 状态机与阶段流转
- 阶段 `state.phase`：`'focus'`（专注）→ `'short'`（短休）→ 循环；每完成 `settings.interval`（默认 4）个专注后进入 `'long'`（长休），长休结束后 `cycleCount` 归零回到专注。
- **跳过（skip）不计番茄**：跳过专注直接进短休，`pomodorosToday` / `cycleCount` / 任务计数都不变。

### 计时模型（重要）
- 计时基于**时间戳**而非纯计数器：运行时保存 `state.endTime = Date.now() + remaining*1000`，每 250ms 的 tick 用 `Math.round((endTime - Date.now())/1000)` 反推剩余秒数。
- **原因**：浏览器会限流后台标签页的定时器，纯 `setInterval` 计数会漂移。新增计时相关代码务必沿用此模型，不要改成递减计数。
- 阶段完成时：专注完成 → 计数 +1（并给绑定任务 +1，已完成任务不计数）→ 决定下一阶段 → 播放声音/通知/闪烁 → 按 `autoStart` 决定是否自动开始。

### localStorage 约定
- Key 统一使用 `pomo_` 前缀：
  - `pomo_settings`：`{ focus, short, long, interval, autoStart }`（分钟为单位）
  - `pomo_state`：`{ day, phase, remaining, running, endTime, pomodorosToday, cycleCount, currentTaskId, tasks: [{id, title, pomodoros, done}] }`
- 跨天处理：`loadState()` 比较 `state.day` 与当前日期，不同则重置今日番茄数与任务计数（任务列表保留）、并强制回到专注阶段。
- 每次 tick 及状态变化都会 `saveState()`（写入频率低，无需节流）。

### 提醒机制
- 声音：Web Audio 振荡器（无音频文件），`AudioContext` 惰性创建（需用户手势解锁）。
- 桌面通知：`Notification` API，仅 HTTPS 下可用；HTTP 下自动降级为声音+闪烁，**不要移除降级逻辑**。
- 视觉：`.ring-wrap` 加 `flash` class 触发 CSS 动画。

### 鉴权与部署
- 鉴权完全在 nginx 层：`nginx.conf` 中 `auth_basic` + `auth_basic_user_file /etc/nginx/.htpasswd`，未授权连页面内容都拿不到。
- 凭据以**容器环境变量** `AUTH_USER` / `AUTH_PASS` 在启动时传入（`docker run -e`）：`entrypoint.sh` 校验变量缺失则 fail fast，用 `htpasswd -bcB` 现场生成 htpasswd 后 `exec` 启动 nginx。**不要改回构建期 ARG** —— 凭据不应写入镜像。
- 修改凭据 = 删除容器后用新环境变量重建；环境变量可通过 `docker inspect` 看到，属容器标准情况。
- `entrypoint.sh` 为 POSIX shell：保持 `#!/bin/sh` 与 `set -e`；Dockerfile 已用 `sed` 去除 CRLF，`.gitattributes` 强制 `*.sh` 为 LF，新增 shell 脚本时保持同样处理。
- **页面代码中不得出现密码、token 或任何鉴权逻辑**（Basic Auth 由服务器强制，客户端做鉴权等于没有）。

## 修改指南

1. **保持单文件**：新功能优先在 `index.html` 内实现；确需新增文件时，同步更新 `.dockerignore`（若影响镜像）。
2. **文档双版同步**：改动影响使用/部署时，需同时更新 `README.md`（英文）与 `README.zh-CN.md`（中文），并保持两份内容一致（README.md 为默认入口，顶部有语言切换链接）。
3. **用户输入必须转义**：任务标题等用户输入插入 DOM 前调用 `escapeHtml()`，防 XSS（页面在本地直开时无 Basic Auth 保护）。
4. **数值输入收敛**：设置项用 `clampInt(value, min, max, fallback)` 约束范围，防止脏数据写入 localStorage。
5. **改动后验证**：
   - 提取内联 JS 跑 `node --check`；
   - 本地打开 `index.html` 手动过一遍：开始→暂停→重置→跳过、任务增删绑、设置保存、刷新恢复；
   - 改动部署相关文件（`nginx.conf`/`Dockerfile`）后，确认容器能构建并正常弹出密码框。
6. **文案**：新增提示文案保持中文、简洁、与现有语气一致。

## 安全注意事项（写代码时牢记）

- 页面可能被部署到公网，仅靠 Basic Auth 防护：不要引入任何会泄露信息的调试输出。
- 不要在前端存储或校验密码（见上）。
- 修改 `nginx.conf` 时保留安全响应头（`X-Content-Type-Options`、`X-Frame-Options`、`Referrer-Policy`）。
- README 的安全说明（HTTPS 必要性、防暴力破解建议）是部署文档的一部分，改动部署方式时需同步评估。
