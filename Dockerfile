# 番茄工作法 - 容器化部署镜像（nginx + Basic Auth）
# 构建时通过 ARG 传入用户名密码并生成 htpasswd 文件
FROM nginx:alpine

# 构建参数：认证用户名与密码（务必在构建时覆盖，不要使用默认值！）
ARG AUTH_USER=pomodoro
ARG AUTH_PASS=please-change-me

# 安装 apache2-utils 生成 htpasswd，生成后卸载以减小镜像体积
RUN apk add --no-cache apache2-utils \
    && htpasswd -bc /etc/nginx/.htpasswd "$AUTH_USER" "$AUTH_PASS" \
    && apk del apache2-utils

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
