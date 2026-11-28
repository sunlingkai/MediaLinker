FROM alpine:3.21

ARG TARGETARCH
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
    SERVER="emby"

# 安装运行依赖、克隆上游源码并按架构安装新版 lego
RUN apk --no-cache add bash nginx nginx-mod-http-js curl busybox git openssl logrotate tzdata grep ca-certificates && \
    cp /usr/share/zoneinfo/$TZ /etc/localtime && \
    echo "$TZ" > /etc/timezone && \
    mkdir -p /var/cache/nginx/emby/image /opt /template && \
    git clone "$REPO_URL" /embyExternalUrl && \
    ARCH="${TARGETARCH:-amd64}" && \
    curl -fsSL -o /tmp/lego.tar.gz "https://github.com/go-acme/lego/releases/download/${LEGO_VERSION}/lego_${LEGO_VERSION}_linux_${ARCH}.tar.gz" && \
    tar -zxf /tmp/lego.tar.gz -C /tmp lego && \
    chmod 755 /tmp/lego && \
    mv /tmp/lego /lego && \
    rm -rf /tmp/*

COPY entrypoint /entrypoint
COPY start_server /start_server
COPY check_certificate /check_certificate
COPY config/logrotate.conf /etc/logrotate.d/medialinker
COPY config /template/config
COPY scripts /scripts

RUN sed -i 's/\r$//' /entrypoint /start_server /check_certificate /etc/logrotate.d/medialinker /scripts/*.sh /template/config/* && \
    chmod 755 /entrypoint /start_server /check_certificate /scripts/*.sh && \
    chmod 644 /etc/logrotate.d/medialinker /template/config/* && \
    COMMIT_ID=$(grep '^SOURCE_COMMIT_ID=' /template/config/envs | awk -F '=' '{print $2}' | tr -d ' \r') && \
    cd /embyExternalUrl && git log --oneline -5 && git checkout "$COMMIT_ID"

HEALTHCHECK --interval=60s --timeout=5s --start-period=15s --retries=3 \
    CMD pgrep -x nginx >/dev/null 2>&1 || exit 1

ENTRYPOINT ["/bin/bash", "/entrypoint"]
