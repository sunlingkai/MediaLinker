
> **Fork 维护与安全/性能审计更新说明**：本仓库 Fork 自 [`zfhxi/MediaLinker`](https://github.com/zfhxi/MediaLinker)，已改由 GitHub Actions 自动构建发布至 GHCR（`ghcr.io/sunlingkai/medialinker:latest`），并完成了全面安全与性能加固：
> - **安全加固**：移除 `start_server` 中高危 `eval` 并对 `SERVER` 做白名单校验；日志屏蔽明文 `ALIST_TOKEN`/`EMBY_API_KEY`；SSL 私钥强制 `chmod 600`；升级古董 `lego v3.7.0` 至 `v4.20.4`（按 `TARGETARCH` 适配 amd64/arm64）；固定基础镜像为 `alpine:3.21`。
> - **稳定性修复**：安装真实 `bash` 解决脚本解释器错配；让 `nginx -g "daemon off;"` 成为容器前台主进程（修复 Nginx 崩溃后容器假活不重启）；修复默认 `SSL_CRON` 语法错误、`check_certificate` 缺失 `setup.sh` 及 `ln -sf` 续签失败问题；启动前增加 `nginx -t` 校验与 `HEALTHCHECK`；修复 `logrotate` 权限配置。
> - **性能调优**：新增 `scripts/optimize-nginx.sh` —— 提升 `worker_connections` 至 `4096`、`multi_accept on`、`tcp_nopush/tcp_nodelay on`、`keepalive_requests 1000`；增加 `proxy_buffer` 内存缓冲（消除海报墙响应落盘写临时文件警告）；将 `partInfoDict` 共享内存由 `4M` 扩容至 `16M`；设置 `resolver_timeout 5s` 及 `access_log` 批量缓冲。

原作者仓库：<https://github.com/thsrite/MediaLinker>

**2025年5月11日**：由于特定原因，维护者弃用了emby2alist，且由于精力有限，因此后续的改动仅在plex2alist上进行非充分测试。推荐使用thsrite大佬的版本。

本项目为自用版。

非容器运行问题请去原作者仓库提issue，请给原作者大佬点赞！

### 部署方式

#### docker部署

```yaml
version: "3.3"
services:
  zmedialinker:
    container_name: zmedialinker
    network_mode: host
    environment:
      - TZ=Asia/Shanghai
      - NGINX_PORT=8091 # 改成你想要的端口
    volumes:
      - ./config:/config # 你需要修改的变量目录
      - ./emby_cache:/var/cache/nginx/emby # emby缓存目录（封面等)。仅配合emby时需要，配合plex时移除该行。
    image: ghcr.io/sunlingkai/medialinker:latest
    restart: always
networks: {}
```

第一次创建容器并启动后，请修改`./config/envs`中的变量，然后重启容器（envs.template只是一个示例模板，不用修改）。

> 注：
> - 在升级镜像时，`./config/envs`不会被覆盖，建议比对`envs`和`envs.template`的差异，按需来添加新版镜像带来的环境变量（比如RouteRule、MediaPathMapping）。
> - emby和jellyfin是同样的配置方式，只需要把部署的jellyfin当作emby来配合本项目使用。

### TODO

- [x] 通过环境变量修改constant-pro.js中的mediaPathMapping。
