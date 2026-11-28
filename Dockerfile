FROM alpine:3.21

ARG LEGO_VERSION=v4.20.4

# 环境变量
ENV LANG="C.UTF-8" \
    TZ="Asia/Shanghai" \
    NGINX_PORT="8091" \
    NGINX_SSL_PORT="8095" \
    REPO_URL="https://github.com/chen3861229/embyExternalUrl" \
    SSL_ENABLE="false" \
    SSL_CRON="0 */2 * * *" \
    SSL_DOMAIN="" \
    AUTO_UPDATE="false" \
    SERVER="emby" \
    LEGO_VERSION="${LEGO_VERSION}"

# 安装运行依赖（轻量层，lego 改为 SSL_ENABLE=true 时按需下载，大幅减小镜像体积）
RUN apk --no-cache add bash nginx nginx-mod-http-js curl busybox git openssl logrotate tzdata grep ca-certificates && \
    cp /usr/share/zoneinfo/$TZ /etc/localtime && \
    echo "$TZ" > /etc/timezone && \
    mkdir -p /var/cache/nginx/emby/image /opt /template

COPY config /template/config
RUN sed -i 's/\r$//' /template/config/* && \
    chmod 644 /template/config/* && \
    COMMIT_ID=$(grep '^SOURCE_COMMIT_ID=' /template/config/envs | awk -F '=' '{print $2}' | tr -d ' \r') && \
    mkdir -p /embyExternalUrl && \
    curl -fsSL "${REPO_URL}/archive/${COMMIT_ID}.tar.gz" | tar -xz --strip-components=1 -C /embyExternalUrl && \
    ls -la /embyExternalUrl/plex2Alist/nginx/conf.d/plex.conf /embyExternalUrl/emby2Alist/nginx/conf.d/emby.conf

COPY entrypoint /entrypoint
COPY start_server /start_server
COPY check_certificate /check_certificate
COPY config/logrotate.conf /etc/logrotate.d/medialinker
COPY scripts /scripts

RUN sed -i 's/\r$//' /entrypoint /start_server /check_certificate /etc/logrotate.d/medialinker /scripts/*.sh && \
    chmod 755 /entrypoint /start_server /check_certificate /scripts/*.sh && \
    chmod 644 /etc/logrotate.d/medialinker

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD grep -qa "nginx: master process" /proc/1/cmdline && grep -qa "[n]ginx: worker process" /proc/[0-9]*/cmdline || exit 1

ENTRYPOINT ["/bin/bash", "/entrypoint"]
