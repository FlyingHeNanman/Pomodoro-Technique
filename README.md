# 🍅 番茄工作法（Pomodoro Technique）

单文件纯前端番茄钟 Web 应用，含 nginx Basic Auth 访问保护，可直接打包成 Docker 容器部署到你的阿里云服务器，只为自己提供服务。

## 功能一览

- **三阶段计时**：专注 25 分钟 / 短休息 5 分钟 / 长休息 15 分钟（默认）
- **自动流转**：专注 → 短休 → 专注…每完成 4 个番茄 → 长休 → 回到专注
- **控制**：开始 / 暂停 / 重置 / 跳过（空格键也可开始/暂停）
- **提醒**：声音 + 浏览器桌面通知 + 页面闪烁（三合一）
- **今日任务**：添加 / 删除 / 绑定当前番茄 / 勾选完成，任务显示已完成番茄数 🍅
- **设置**：自定义各阶段时长、长休间隔、是否自动开始下一阶段
- **持久化**：localStorage 保存设置、任务、今日番茄数与阶段状态（刷新不丢）
- **访问保护**：nginx Basic Auth，输入密码才能访问页面

## 文件结构

```
Pomodoro-Technique/
├── index.html      # 应用本体（内联 CSS/JS，零依赖）
├── nginx.conf      # nginx 配置（Basic Auth + 安全响应头）
├── Dockerfile      # 容器镜像（构建时生成 htpasswd）
└── .dockerignore
```

## 本地使用（无需部署）

直接双击打开 `index.html` 即可，纯本地运行，无密码保护。

## 容器化部署（阿里云服务器）

### 方式一：构建时指定密码（简单，密码会写进镜像）

```bash
docker build \
  --build-arg AUTH_USER=你的用户名 \
  --build-arg AUTH_PASS=你的密码 \
  -t pomodoro:latest .

docker run -d --name pomodoro --restart unless-stopped -p 8080:80 pomodoro:latest
```

然后访问 `http://服务器公网IP:8080`，浏览器会弹出密码框。

> ⚠️ 密码含 `$`、`!`、空格等特殊字符时请用引号包裹，避免被 shell 解释。密码会以哈希形式留在镜像层中，仅限个人服务器使用可接受。

### 方式二：运行时挂载 htpasswd（推荐，密码不进镜像）

```bash
# 1. 生成 htpasswd 文件（任选一台有 Docker 的机器）
docker run --rm httpd:2.4-alpine htpasswd -bnB 你的用户名 你的密码 > htpasswd

# 2. 构建镜像（不传 AUTH_PASS，或用默认值即可，反正会被挂载文件覆盖）
docker build -t pomodoro:latest .

# 3. 运行并挂载 htpasswd（只读）
docker run -d --name pomodoro --restart unless-stopped \
  -p 8080:80 \
  -v "$(pwd)/htpasswd:/etc/nginx/.htpasswd:ro" \
  pomodoro:latest
```

修改密码只需重新生成 `htpasswd` 文件并重启容器：

```bash
docker run --rm httpd:2.4-alpine htpasswd -bnB 新用户名 新密码 > htpasswd
docker restart pomodoro
```

### 服务器放行端口

在阿里云控制台 → 安全组中放行 8080 端口（入方向）。若想隐藏端口，也可用 nginx/Caddy 反代到 80/443。

## 安全说明（务必阅读）

1. **Basic Auth 明文传输**：未配置 TLS 时密码是明文传输的，公网部署**强烈建议启用 HTTPS**。可用 Caddy 自动签发证书反代，或阿里云免费 SSL 证书 + nginx 443 配置。
2. **桌面通知需要 HTTPS**：浏览器 Notification API 仅在 HTTPS（或 localhost）下可用。HTTP 下会自动降级为「声音 + 页面闪烁」，不影响使用。
3. **防暴力破解**：本应用按单用户个人服务设计，未做登录限速。如需更强防护，可在入口加 fail2ban，或通过安全组/防火墙把 8080 端口限制为仅你的来源 IP 可访问。
4. **数据存于浏览器 localStorage**：换设备/清缓存会丢失任务与统计，适合个人轻量使用。

## 技术说明

- 纯前端单文件，无任何依赖，双击即用
- 计时基于时间戳（`endTime`）计算，后台标签页被浏览器限流也不会漂移
- 每秒钟写入 localStorage，刷新页面可恢复进行中的番茄
- 新的一天自动重置「今日番茄数」与任务番茄计数（任务列表保留）
