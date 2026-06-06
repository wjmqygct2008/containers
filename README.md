# containers — 通用容器基础设施

本仓库通过根目录的 `docker-compose.yml` 统一管理所有中间件容器，与 hadoop-cluster-v2 共用 Docker 网络 `my-network-v2`（192.10.6.0/24），在 OrbStack 中以 `containers` 项目分组展示。

---

## 架构概览

### 网络拓扑

所有容器接入外部 Docker 网络 `my-network-v2`，与 `hadoop-cluster-v2` 集群在同一网络内，容器间可通过 IP/服务名互通。

| 网络名 | 网段 | 用途 |
|--------|------|------|
| `my-network-v2` | `192.10.6.0/24` | hadoop-cluster-v2 + containers 共用 |

> **注意**：`hadoop-cluster-v2` 占用 `192.10.6.90 - 192.10.6.109`（含间隙），containers 项目使用 `.80 - .89` 段，互不冲突。

### IP 分配总表

| IP | 服务 | 说明 |
|----|------|------|
| `192.10.6.80` | es-setup | ES 证书初始化（瞬时容器） |
| `192.10.6.81` | es01 | Elasticsearch 节点 1 |
| `192.10.6.82` | es02 | Elasticsearch 节点 2 |
| `192.10.6.83` | es03 | Elasticsearch 节点 3 |
| `192.10.6.84` | kibana | Kibana 可视化 |
| `192.10.6.87` | mysql57 | MySQL 5.7 |
| `192.10.6.88` | mysql80 | MySQL 8.0 |
| `192.10.6.89` | redis | Redis 缓存 |

### OrbStack 分组

所有服务统一在 `containers` 项目下，OrbStack 中以单一项目组展示：

| 项目名 | 管理文件 | 容器前缀 |
|--------|----------|-----------|
| `containers` | `docker-compose.yml`（根目录） | `containers-*` |

> 如需按组件启动，可使用 `docker compose up -d <服务名>`：
> ```bash
> docker compose up -d es01 es02 es03     # 仅启动 ES
> docker compose up -d mysql57 mysql80    # 仅启动 MySQL
> docker compose up -d redis              # 仅启动 Redis
> ```

---

## 环境变量

所有变量在根目录 `.env` 中统一管理。

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `ELASTIC_PASSWORD` | ES `elastic` 用户密码 | `123456` |
| `KIBANA_PASSWORD` | ES `kibana_system` 密码 | `123abc` |
| `STACK_VERSION` | ES/Kibana 版本 | `8.8.0` |
| `CLUSTER_NAME` | ES 集群名 | `docker-cluster` |
| `ES_PORT` | ES 对外端口 | `9200` |
| `KIBANA_PORT` | Kibana 对外端口 | `5601` |
| `MEM_LIMIT` | ES 每容器内存上限（字节） | `1073741824`（1GB） |
| `MYSQL_ROOT_PASSWORD` | MySQL root 密码 | `123456` |
| `MYSQL57_PORT` | MySQL 5.7 对外端口 | `3307` |
| `MYSQL80_PORT` | MySQL 8.0 对外端口 | `3306` |
| `REDIS_PASSWORD` | Redis 密码 | `123456` |
| `REDIS_PORT` | Redis 对外端口 | `6379` |
| `COMPOSE_PROJECT_NAME` | OrbStack 项目名 | `containers` |

> `.env` 已加入 `.gitignore`，不会提交到 Git。

---

## 组件详情

### Elasticsearch 8.8.0 集群

3 节点 + Kibana，启用 xpack.security（用户名密码认证 + HTTP/Transport 层 TLS）。

| 服务 | IP | 说明 |
|------|----|------|
| `es-setup` | `192.10.6.80` | 首次启动时生成 CA 证书、节点证书，设置 kibana_system 密码（瞬时容器） |
| `es01` / `es02` / `es03` | `.81-.83` | ES 数据节点 |
| `kibana` | `192.10.6.84` | Kibana Web 界面 |

**证书说明：**
- 由 es-setup 容器自动生成，存储在 `certs` 卷中
- 包含节点 IP（192.10.6.81-83）和 localhost DNS 名
- 修改 IP 后需删除 `certs` 卷重新生成：`docker compose down -v && docker compose up -d`

**访问入口：**

| 服务 | 地址 | 账号 |
|------|------|------|
| Kibana | <https://localhost:5601> | `elastic` / `123456` |
| ES API | <https://localhost:9200> | `elastic` / `123456` |

### MySQL

两个独立版本，通过不同端口区分。

| 服务 | 版本 | IP | 端口 | root 密码 |
|------|------|-----|------|-----------|
| `mysql57` | 5.7 | `192.10.6.87` | `3307:3306` | `123456` |
| `mysql80` | 8.0.36 | `192.10.6.88` | `3306:3306` | `123456` |

```bash
# 连接 MySQL 5.7
mysql -h 127.0.0.1 -P 3307 -u root -p

# 连接 MySQL 8.0
mysql -h 127.0.0.1 -P 3306 -u root -p
```

### Redis

单节点，启用 AOF 持久化。

| 服务 | 版本 | IP | 端口 | 密码 |
|------|------|-----|------|------|
| `redis` | 7.2.4 | `192.10.6.89` | `6379:6379` | `123456` |

```bash
redis-cli -h 127.0.0.1 -p 6379 -a 123456
```

---

## 快速开始

### 前置条件

1. Docker / OrbStack 已安装运行
2. 外部网络 `my-network-v2` 已创建（由 hadoop-cluster-v2 创建，若不存在需手动创建）：
   ```bash
   docker network create --subnet=192.10.6.0/24 my-network-v2
   ```

### 启动全部服务

```bash
docker compose up -d
```

> 首次启动 ES 集群时，es-setup 会生成证书，耗时较长（约 2-5 分钟）。

### 按需启动

```bash
# 仅 ES 集群
docker compose up -d es-setup es01 es02 es03 kibana

# 仅 MySQL
docker compose up -d mysql57 mysql80

# 仅 Redis
docker compose up -d redis
```

### 日常管理

```bash
docker compose ps          # 查看所有容器状态
docker compose logs -f     # 跟踪日志
docker compose stop        # 停止（保留卷）
docker compose down        # 停止 + 删除容器（保留卷）
docker compose down -v     # 停止 + 删除容器和卷（⚠️ 数据丢失）
```

---

## 镜像管理

### GitHub（代码托管）

- 仓库地址：<https://github.com/wjmqygct2008/containers.git>（待创建远程仓库后关联）

### 阿里云 ACR（镜像托管）

- 地址：<https://cr.console.aliyun.com>
- 登录：`docker login --username=hsquare registry.cn-hangzhou.aliyuncs.com`
- 镜像命名规范：`registry.cn-hangzhou.aliyuncs.com/lihanmo/[仓库名称]:[标签]`

### 构建与推送流程

```
本地构建镜像
    ↓
docker tag 到阿里云仓库
    ↓
docker push 到阿里云 ACR
    ↓
其他环境 docker pull 部署
```

参考工作流图：

![工作流](image/README/yuque_diagram.png)

---

## 项目结构

```
containers/
├── README.md                 # 项目总文档（本文件）
├── docker-compose.yml        # 统一 compose（所有组件）
├── .env                      # 环境变量（不提交）
├── .gitignore
├── elasticsearch/            # ES 子项目（可独立运行）
│   ├── docker-compose.yml
│   └── .env
├── mysql/                    # MySQL 子项目（可独立运行）
│   ├── docker-compose.yml
│   └── .env
├── redis/                    # Redis 子项目（可独立运行）
│   ├── docker-compose.yml
│   └── .env
└── image/README/
    └── yuque_diagram.png
```

---

## 注意事项

1. **与 hadoop-cluster-v2 隔离**：不触碰 hadoop-cluster-v2 的任何文件、容器、卷、网络配置。
2. **`.env` 不提交**：密码等敏感信息不会进入 Git。
3. **证书重建**：修改 ES 节点 IP 后，运行 `docker compose down -v` 删除旧卷，重新 `up` 以重新生成证书。
4. **OrbStack 按需启动**：使用 `docker compose up -d <服务名>` 选择性启动所需组件。
5. **MySQL 5.7 端口 3307**：与 MySQL 8.0 的 3306 区分，避免端口冲突。
