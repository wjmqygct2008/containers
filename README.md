# containers — 通用容器基础设施

本仓库用于管理各类通用中间件的 Docker 容器配置，支持按需启动、与 hadoop-cluster-v2 共用同一 Docker 网络（my-network-v2），在 OrbStack 中以独立项目分组展示。

---

## 架构概览

### 网络拓扑

所有容器接入外部 Docker 网络 `my-network-v2`（网段 `192.10.6.0/24`），与 `hadoop-cluster-v2` 集群在同一网络内，容器间可通过 IP/容器名互通。

| 网络名 | 网段 | 用途 |
|--------|------|------|
| `my-network-v2` | `192.10.6.0/24` | hadoop-cluster-v2 + containers 共用 |

> **注意**：`hadoop-cluster-v2` 占用 `192.10.6.90 - 192.10.6.109`（含间隙），containers 项目使用 `.80 - .89` 段，互不冲突。

### IP 分配总表

| IP | 组件 | 说明 |
|----|------|------|
| `192.10.6.80` | ES setup | 证书初始化容器（瞬时） |
| `192.10.6.81` | ES es01 | 节点 1 |
| `192.10.6.82` | ES es02 | 节点 2 |
| `192.10.6.83` | ES es03 | 节点 3 |
| `192.10.6.84` | Kibana | ES 可视化 |
| `192.10.6.87` | MySQL 5.7 | 关系型数据库 |
| `192.10.6.88` | MySQL 8.0 | 关系型数据库 |
| `192.10.6.89` | Redis | 缓存 |

### OrbStack 分组

每个子目录通过 `COMPOSE_PROJECT_NAME` 设置项目名，在 OrbStack 中独立分组：

| 项目名 | 目录 | 容器前缀 |
|--------|------|-----------|
| `containers-es` | `elasticsearch/` | `containers-es-*` |
| `containers-mysql` | `mysql/` | `containers-mysql-*` |
| `containers-redis` | `redis/` | `containers-redis-*` |

---

## 组件

### Elasticsearch 8.8.0 集群

**目录**：`elasticsearch/`

3 节点 + Kibana，启用 xpack.security（用户名密码认证 + HTTP/Transport 层 TLS）。

#### 环境变量（`.env`）

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `ELASTIC_PASSWORD` | `elastic` 用户密码（≥6 位） | `123456` |
| `KIBANA_PASSWORD` | `kibana_system` 用户密码（≥6 位） | `123abc` |
| `STACK_VERSION` | ES/Kibana 镜像版本 | `8.8.0` |
| `CLUSTER_NAME` | 集群名 | `docker-cluster` |
| `ES_PORT` | ES REST API 映射端口 | `9200` |
| `KIBANA_PORT` | Kibana Web 映射端口 | `5601` |
| `MEM_LIMIT` | 每容器内存上限（字节） | `1073741824`（1GB） |
| `COMPOSE_PROJECT_NAME` | OrbStack 项目分组名 | `containers-es` |

> `.env` 文件包含密码，**已加入 `.gitignore`，不会提交到 Git**。

#### 服务说明

| 服务 | 说明 |
|------|------|
| `setup` | 首次启动时生成 CA 证书、节点证书，并设置 `kibana_system` 密码（瞬时容器，完成后自动退出） |
| `es01`/`es02`/`es03` | ES 数据节点，组成 3 节点集群 |
| `kibana` | Kibana Web 界面，连接 `es01:9200` |

#### 证书说明

- 证书由 `setup` 容器自动生成，存储在 `certs` 卷中
- 证书中包含节点 IP（`192.10.6.81-83`）和 `localhost` DNS 名
- 修改 IP 后需删除 `certs` 卷重新生成证书

#### 启动步骤

```bash
cd elasticsearch

# 首次启动（会执行 setup 生成证书，耗时较长）
docker compose up -d

# 查看日志
docker compose logs -f

# 停止（不删除卷）
docker compose stop

# 停止并删除容器（保留卷）
docker compose down
```

#### 访问入口

| 服务 | 地址 | 账号 |
|------|------|------|
| Kibana Web | https://localhost:5601 | `elastic` / `123456` |
| ES REST API | https://localhost:9200 | `elastic` / `123456` |

```bash
# CLI 验证
curl -ku elastic:123456 https://localhost:9200
```

---

### MySQL（5.7 / 8.0）

**目录**：`mysql/`（待完善 docker-compose.yml）

规划两个独立容器，分别运行 MySQL 5.7 和 8.0，适配不同应用需求。

| 版本 | 容器名 | IP | 端口映射 |
|------|--------|----|---------|
| 5.7 | `containers-mysql57` | `192.10.6.87` | `3306:3306` |
| 8.0 | `containers-mysql80` | `192.10.6.88` | `3306:3306` |

```bash
# MySQL 8.0 示例（docker run，待迁移至 docker-compose）
docker run -d \
  --name mysql80 \
  --privileged=true \
  --network=my-network-v2 \
  --ip=192.10.6.88 \
  -p 3306:3306 \
  -v mysql80_data:/var/lib/mysql \
  -v mysql80_conf:/etc/mysql/conf.d \
  -v mysql80_logs:/logs \
  -e MYSQL_ROOT_PASSWORD="123456" \
  -e TZ=Asia/Shanghai \
  mysql:8.0.36
```

---

### Redis

**目录**：`redis/`（待完善 docker-compose.yml）

规划单节点 Redis 容器，启用 AOF 持久化。

| 属性 | 值 |
|------|-----|
| 容器名 | `containers-redis` |
| IP | `192.10.6.89` |
| 端口映射 | `6379:6379` |
| 密码 | `123456` |

```bash
# 示例（docker run，待迁移至 docker-compose）
docker run -d \
  --name redis \
  --network=my-network-v2 \
  --ip=192.10.6.89 \
  -p 6379:6379 \
  -v redis_data:/data \
  -v redis_conf:/etc/redis/redis.conf \
  redis:7.2.4 \
  redis-server /etc/redis/redis.conf \
  --appendonly yes \
  --requirepass 123456
```

---

## 快速开始

### 前置条件

1. Docker / OrbStack 已安装运行
2. 外部网络 `my-network-v2` 已创建（由 hadoop-cluster-v2 项目创建，若不存在需手动创建）：
   ```bash
   docker network create --subnet=192.10.6.0/24 my-network-v2
   ```

### 启动 Elasticsearch 集群

```bash
cd elasticsearch
docker compose up -d
```

### 启动 MySQL（待 docker-compose 完善后）

```bash
cd mysql
docker compose up -d
```

### 启动 Redis（待 docker-compose 完善后）

```bash
cd redis
docker compose up -d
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
├── README.md              # 项目总文档（本文件）
├── PLAN.md                # 重构计划
├── .gitignore
├── elasticsearch/
│   ├── docker-compose.yml
│   └── .env              # 不提交（含密码）
├── mysql/                 # 待完善
│   ├── docker-compose.yml
│   └── .env
├── redis/                 # 待完善
│   ├── docker-compose.yml
│   └── .env
└── image/
    └── README/
        └── yuque_diagram.png
```

---

## 注意事项

1. **与 hadoop-cluster-v2 隔离**：containers 项目不触碰 hadoop-cluster-v2 的任何文件、容器、卷、网络配置。
2. **`.env` 不提交**：所有含密码的 `.env` 文件已加入 `.gitignore`。
3. **证书重建**：修改 ES 节点 IP 后，需删除 `containers-es_certs` 卷，让 `setup` 容器重新生成证书。
4. **OrbStack 按需启动**：各组件在 OrbStack 中独立分组，可按需启动/停止，不必全部运行。
