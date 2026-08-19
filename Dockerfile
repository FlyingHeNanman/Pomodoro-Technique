# 番茄工作法 - 容器化部署镜像（nginx + Basic Auth）
# AUTH_USER / AUTH_PASS 在容器启动时通过环境变量传入（docker run -e），不写入镜像
FROM nginx:alpine

# 安装 apache2-utils：entrypoint.sh 启动时生成 htpasswd 需要 htpasswd 命令，故保留在最终镜像中
RUN apk add --no-cache apache2-utils

# 启动脚本：校验环境变量 -> 生成 htpasswd -> 启动 nginx
COPY entrypoint.sh /entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh && chmod +x /entrypoint.sh

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html

EXPOSE 80

ENTRYPOINT ["/entrypoint.sh"]
CMD ["nginx", "-g", "daemon off;"]
