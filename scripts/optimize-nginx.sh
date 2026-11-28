#!/bin/bash
# shellcheck shell=bash
# Nginx 性能与内存缓冲优化（兼容 plex / emby）
set -uo pipefail
source /scripts/setup.sh

pretty_echo IN "应用 Nginx 性能与缓冲调优..."

NGINX_MAIN="/etc/nginx/nginx.conf"
SERVER_CONF="/etc/nginx/conf.d/${SERVER}.conf"

# 1. 提高文件描述符上限与并发连接数并开启 multi_accept
if [ -f "$NGINX_MAIN" ]; then
  if ! grep -q "worker_rlimit_nofile" "$NGINX_MAIN"; then
    if grep -q "^[[:space:]]*worker_processes" "$NGINX_MAIN"; then
      sed -i '/^[[:space:]]*worker_processes/a worker_rlimit_nofile 65535;' "$NGINX_MAIN"
    else
      sed -i '1i worker_rlimit_nofile 65535;' "$NGINX_MAIN"
    fi
  fi
  sed -i 's/worker_connections[[:space:]]\+1024;/worker_connections 4096;\n    multi_accept on;/' "$NGINX_MAIN"
  # 启用 tcp_nopush & tcp_nodelay
  sed -i 's/#tcp_nopush on;/tcp_nopush on;\n    tcp_nodelay on;/' "$NGINX_MAIN"
  # 提高 keepalive 复用请求数 & 配置上游代理内存缓冲（避免海报/API响应频繁落盘写临时文件）
  sed -i 's/keepalive_timeout 65;/keepalive_timeout 65;\n    keepalive_requests 1000;\n    proxy_buffer_size 128k;\n    proxy_buffers 16 128k;\n    proxy_busy_buffers_size 256k;\n    proxy_temp_file_write_size 256k;/' "$NGINX_MAIN"
  # 开启 access_log 批量缓冲减少磁盘零碎写入
  sed -i 's|access_log /var/log/nginx/access.log main;|access_log /var/log/nginx/access.log main buffer=64k flush=5s;|' "$NGINX_MAIN"
  pretty_echo OK "nginx.conf 连接数、代理内存缓冲与日志缓冲已优化!"
fi

# 2. 扩容 partInfoDict 共享内存字典（4M -> 16M）减少大型云盘库 LRU 淘汰，并设置 DNS 解析超时
if [ -f "$SERVER_CONF" ]; then
  sed -i 's/zone=partInfoDict:4M/zone=partInfoDict:16M/g' "$SERVER_CONF"
  if ! grep -q "resolver_timeout" "$SERVER_CONF"; then
    sed -i '/^[[:space:]]*resolver /a\    resolver_timeout 5s;' "$SERVER_CONF"
  fi
  pretty_echo OK "${SERVER}.conf 共享内存缓存(partInfoDict=16M)与DNS超时已优化!"
fi
