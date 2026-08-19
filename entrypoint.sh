#!/bin/sh
# 番茄工作法容器入口脚本
# 从环境变量 AUTH_USER / AUTH_PASS 生成 htpasswd，然后启动 nginx。
# 凭据不写入镜像，仅在容器启动时通过 docker run -e 传入。

set -e

# 必需的环境变量：缺失时容器启动失败（fail fast，避免无保护运行）
: "${AUTH_USER:?AUTH_USER 环境变量未设置，请使用 docker run -e AUTH_USER=...}"
: "${AUTH_PASS:?AUTH_PASS 环境变量未设置，请使用 docker run -e AUTH_PASS=...}"

# 生成 bcrypt 哈希的 htpasswd 文件（nginx 支持 $2y$ 格式）
htpasswd -bcB /etc/nginx/.htpasswd "$AUTH_USER" "$AUTH_PASS"

# 将控制权交给 CMD（nginx）
exec "$@"
