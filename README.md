# containers — 通用容器基础设施

> 统一管理各类中间件容器，与 hadoop-cluster-v2 共用 `my-network-v2` 网络，支持按需启动。

---

## 快速开始

```bash
# 前置：确保网络存在
docker network create --subnet=192.10.6.0/24 my-network-v2 2>/dev/null || true

# 启动全部服务
docker compose up -d

# 按需启动
docker compose up -d es01 es02 es03 kibana   # 仅 ES 集群
docker compose up -d mysql57 mysql80            # 仅 MySQL
docker compose up -d redis                      # 仅 Redis
```

访问入口：

| 服务 | 地址 | 账号 |
|------|------|------|
| Kibana | https://localhost:5601 | `elastic` / 见 `.env` |
| ES API | https://localhost:9200 | `elastic` / 见 `.env` |
| MySQL 5.7 | 127.0.0.1:3307 | `root` / 见 `.env` |
| MySQL 8.0 | 127.0.0.1:3306 | `root` / 见 `.env` |
| Redis | 127.0.0.1:6379 | 见 `.env` |

---

## 架构

### 网络与 IP

所有容器接入外部网络 `my-network-v2`（`192.10.6.0/24`），与 hadoop-cluster-v2 共用但 IP 段隔离：

| IP 段 | 用途 | 说明 |
|--------|------|------|
| `.80-.84` | ES 集群 | setup + 3 节点 + Kibana |
| `.87` | MySQL 5.7 | 端口 3307 |
| `.88` | MySQL 8.0 | 端口 3306 |
| `.89` | Redis | 端口 6379 |
| `.90-.109` | ⛔ hadoop-cluster-v2 | **不触碰** |

### 服务一览

共 8 个服务，均通过根目录 `docker-compose.yml` 统一管理：

| 服务 | 镜像 | IP | 说明 |
|------|------|-----|------|
| `es-setup` | ES 8.8.0 | `.80` | 证书初始化（瞬时） |
| `es01`/`es02`/`es03` | ES 8.8.0 | `.81-.83` | 3 节点集群 |
| `kibana` | Kibana 8.8.0 | `.84` | Web 可视化 |
| `mysql57` | mysql:5.7 | `.87` | MySQL 5.7 |
| `mysql80` | mysql:8.0.36 | `.88` | MySQL 8.0 |
| `redis` | redis:7.2.4 | `.89` | Redis |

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

```bash
docker compose ps                    # 查看状态
docker compose logs -f [服务名]      # 查看日志
docker compose stop                   # 停止（保留卷）
docker compose down                  # 停止 + 删容器（保留卷）
docker compose down -v               # ⚠️ 停止 + 删容器和卷（数据丢失）
```

### ES 证书重建

修改 IP 或证书异常时，删除卷让 `es-setup` 重新生成：

```bash
docker compose down -v
docker volume rm containers_certs
docker compose up -d es-setup
```

---

## 项目结构

```
containers/
├── docker-compose.yml     # 统一编排文件（所有组件）
├── .env                    # 环境变量（不提交）
├── .env.example           # 环境变量模板（提交）
├── .gitignore
├── README.md              # 本文档
├── elasticsearch/         # ES 子项目（可独立运行）
│   └── docker-compose.yml
├── mysql/                 # MySQL 子项目（可独立运行）
├── redis/                 # Redis 子项目（可独立运行）
└── image/README/
    └── yuque_diagram.png  # 镜像工作流图
```

---

## 注意事项

1. **与 hadoop-cluster-v2 隔离**：不触碰其任何文件、容器、卷、网络（IP `.90-.109`）。
2. **`.env` 不提交**：含密码，已加入 `.gitignore`。
3. **首次启动 ES 较慢**：`es-setup` 生成证书需 2-5 分钟，请耐心等待。
4. **OrbStack 分组**：所有服务在 OrbStack 中显示为 `containers` 项目组。
