# containers — 通用容器基础设施

> 统一管理各类中间件容器，与 hadoop-cluster-v2 共用 `my-network-v2` 网络，**支持按需启动**。

---

## 快速开始

```bash
# 前置：确保网络存在
docker network create --subnet=192.10.6.0/24 my-network-v2 2>/dev/null || true

# 首次启动全部服务（es-setup 自动生成证书，约 2-5 分钟）
docker compose up -d

# 后续日常启动（证书已存在，秒级）
docker compose up -d
```

### 按需启动

只想启动某类组件时，**必须显式带上 es-setup**（ES 组件依赖它生成/检查证书）：

```bash
# ES 集群 + Kibana（es-setup → es01 → es02 → es03 → kibana）
docker compose up -d es-setup es01 es02 es03 kibana

# 仅 MySQL
docker compose up -d mysql57 mysql80

# 仅 Redis
docker compose up -d redis

# 仅 MySQL 5.7
docker compose up -d mysql57
```

> **注意**：不加 es-setup 启动 ES 组件会报 "service es-setup didn't complete successfully"，因为 `depends_on` 要求 es-setup 先就绪。

### 访问入口

| 服务 | 地址 | 账号 |
|------|------|------|
| ES API | https://localhost:9200 | `elastic` / 见 `.env` |
| Kibana | http://localhost:5601 | `elastic` / 见 `.env` |
| MySQL 5.7 | 127.0.0.1:3307 | `root` / 见 `.env` |
| MySQL 8.0 | 127.0.0.1:3306 | `root` / 见 `.env` |
| Redis | 127.0.0.1:6379 | 见 `.env` |

---

## 架构

### 网络

所有容器接入外部网络 `my-network-v2`（`192.10.6.0/24`），与 hadoop-cluster-v2 共用但 IP 段隔离：

| IP | 服务 | 说明 |
|-----|------|------|
| `.80` | es-setup | 证书初始化（一次性） |
| `.81` | es01 | ES 主节点 |
| `.82` | es02 | ES 数据节点 |
| `.83` | es03 | ES 数据节点 |
| `.84` | kibana | Web 可视化 |
| `.87` | mysql57 | MySQL 5.7 (端口 3307) |
| `.88` | mysql80 | MySQL 8.0 (端口 3306) |
| `.89` | redis | Redis (端口 6379) |
| `.90-.109` | ⛔ hadoop-cluster-v2 | **不触碰** |

### 启动依赖链

```
es-setup ──→ es01 ──→ es02 ──→ es03 ──→ kibana
(证书/bootstrapping)      (各节点依次启动，kibana 等全部 healthy)
mysql57 / mysql80 / redis —— 独立启动，无依赖关系
```

### 镜像平台

Apple Silicon (M1/M2/M3) 上默认使用 arm64 原生镜像，性能更好。仅 MySQL 5.7 无 arm64 镜像，走 Rosetta 模拟。

| 镜像 | 平台 |
|------|------|
| ES 8.8.0 / Kibana 8.8.0 | arm64 |
| MySQL 8.0.36 | arm64 |
| Redis 7.2.4 | arm64 |
| MySQL 5.7 | amd64 (Rosetta) |

---

## 环境变量

在 `.env` 中统一配置（该文件已加入 `.gitignore`，不提交）。

可参考 `.env.example` 模板创建自己的 `.env`。

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `ELASTIC_PASSWORD` | — | ES `elastic` 用户密码 |
| `KIBANA_PASSWORD` | — | ES `kibana_system` 密码 |
| `MYSQL_ROOT_PASSWORD` | — | MySQL root 密码 |
| `REDIS_PASSWORD` | — | Redis 密码 |
| `MYSQL57_PORT` | `3307` | MySQL 5.7 对外端口 |
| `MYSQL80_PORT` | `3306` | MySQL 8.0 对外端口 |
| `ES_PORT` | `9200` | ES 对外端口 |
| `KIBANA_PORT` | `5601` | Kibana 对外端口 |

---

## 日常管理

### 状态与日志

```bash
docker compose ps                    # 查看所有容器状态
docker compose logs -f [服务名]      # 查看日志（follow 模式）
docker compose logs --tail 50 es01   # 查看最后 50 行
```

### 健康检查验证

```bash
# ES 集群状态
curl -s --cacert <(docker cp containers-es01-1:/usr/share/elasticsearch/config/certs/ca/ca.crt /dev/stdout) \
  -u elastic:${ELASTIC_PASSWORD} https://localhost:9200/_cluster/health?pretty

# MySQL
docker exec containers-mysql57 mysqladmin ping -h localhost
docker exec containers-mysql80 mysqladmin ping -h localhost

# Redis
docker exec containers-redis redis-cli -a ${REDIS_PASSWORD} ping
```

### 启停

```bash
docker compose start                  # 启动已停止的容器（保留数据）
docker compose stop                   # 停止容器（保留卷）
docker compose down                   # 停止 + 删除容器（保留卷）
docker compose down -v                # ⚠️ 停止 + 删除卷（数据丢失！）
docker compose restart [服务名]       # 重启特定服务
```

---

## 故障排查

### es-setup 状态异常

es-setup 完成证书初始化后会正常退出 (Exited 0)。如果启动 ES 组件时报错：

```bash
# 查看 es-setup 状态
docker ps -a --filter name=es-setup

# 如果状态为 Exited，先删除再重新创建
docker rm containers-es-setup-1
docker compose up -d es-setup es01 es02 es03 kibana
```

### ES 证书重建

修改 IP 或证书异常时：

```bash
docker compose down -v
docker volume rm containers_certs
docker compose up -d
```

### 镜像未找到 (no matching manifest)

手动拉取 arm64 镜像：

```bash
docker pull --platform linux/arm64 docker.elastic.co/elasticsearch/elasticsearch:8.8.0
docker pull --platform linux/arm64 docker.elastic.co/kibana/kibana:8.8.0
docker pull --platform linux/arm64 mysql:8.0.36
docker pull --platform linux/arm64 redis:7.2.4
```

### 端口冲突

修改 `.env` 中的端口变量即可：
```bash
MYSQL57_PORT=13307
MYSQL80_PORT=13306
```

---

## 项目结构

```
containers/
├── docker-compose.yml     # 统一编排（所有组件，单一入口）
├── .env                   # 环境变量（不提交）
├── .env.example           # 环境变量模板（提交）
├── .gitignore
├── README.md
├── elasticsearch/         # 空目录（历史遗留，无实际文件）
├── mysql/                 # 空目录（历史遗留）
├── redis/                 # 空目录（历史遗留）
└── image/README/          # 文档用图片
```

> **注意**：所有服务统一由根目录 `docker-compose.yml` 管理。子目录（elasticsearch/mysql/redis）下的旧 compose 文件已清理，不要在其中创建新的编排配置。

---

## 注意事项

1. **与 hadoop-cluster-v2 隔离**：不触碰其任何文件、容器、卷、网络（IP `.90-.109`）。
2. **`.env` 不提交**：含密码，已加入 `.gitignore`。
3. **es-setup 必须随 ES 组件启动**：按需启动 ES 时要显式带上 `es-setup`。
4. **首次启动 ES 较慢**：证书生成需 2-5 分钟，后续启动秒级。
5. **OrbStack 分组**：所有服务在 OrbStack 中显示为 `containers` 项目组。
