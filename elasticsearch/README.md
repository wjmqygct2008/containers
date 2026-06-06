# es-cluster

## \.env 文件说明

> + 在 Docker Compose 中，使用 `.env` 文件来设置环境变量，并在 `docker-compose.yml`中读取这些环境变量。`.env` 文件中的变量会自动注入到 Docker Compose 的环境中，然后可以在 `docker-compose.yml`文件中使用 ${VARIABLE} 的语法引用这些环境变量。
>
> + 使用 `.env` 文件来设置环境变量并在 Docker Compose 中读取这些环境变量是 Docker Compose 的一个特性。`.env` 文件通常用于存储项目中的敏感信息或配置，并在 Docker Compose 文件中引用这些变量，以便在容器中使用。
>
> + 在 Docker Compose 中，`.env` 文件默认是 Docker Compose 根目录下的一个特殊文件，用于定义项目级别的环境变量。这意味着 Docker Compose 会自动加载位于项目根目录下的 `.env` 文件，并将其中定义的环境变量注入到 Docker 容器中。

## Docker Compose 文件说明

> 1. `.env`	文件中定义了 es 镜像版本 `8.8.0`
> 2. 版本声明：文件开头指定了使用的Docker Compose版本为2.2。
> 3. 定义服务：文件主体部分定义了多个服务，包括 `setup`、`es01`、`es02`、`es03`和 `kibana`。
>    * `setup`服务：用于设置Elasticsearch集群的证书和密码。它使用Elasticsearch镜像，并在容器启动时执行一段脚本。脚本会检查环境变量 `ELASTIC_PASSWORD`和 `KIBANA_PASSWORD`是否已设置，创建CA证书和节点证书，设置文件权限，等待Elasticsearch可用，并设置Kibana系统用户密码。该服务还定义了一个健康检查，检查CA证书是否存在。
>    * `es01`、`es02`和 `es03`服务：这些服务分别代表Elasticsearch集群中的三个节点。它们使用相同的Elasticsearch镜像，并共享相同的环境变量和配置，但每个节点有自己的数据卷和IP地址。这些服务也定义了健康检查，检查节点是否可用。
>    * `kibana`服务：用于部署Kibana。它使用Kibana镜像，并将Elasticsearch的证书和数据卷挂载到容器中。该服务还定义了环境变量和健康检查。
> 4. 网络配置：文件末尾定义了一个名为 `my_network`的网络，并指定其为外部网络。
>    这个Docker Compose配置文件通过定义多个服务和它们之间的依赖关系，以及它们与外部网络的连接，实现了Elasticsearch和Kibana集群的自动化部署和配置。

## 构建过程

### 资源准备

+ .env 文件
+ 创建一个专属的 docker 虚拟网络
  + `docker network create --subnet=192.10.5.0/24 my_network`
  + 建议使用和 hadoop-cluster-v2 项目相同的网络 `my-network-v2`
    + 网段：`192.10.6.0/24`
+ es、kibana 镜像版本选择
+ docker-compose.yml 文件

## docker compose 运行

### 启动集群

```bash
# 在 docker-compose.yml 所在目录执行：
docker-compose up -d

# 任意目录执行：
docker-compose -f [绝对路径]/docker-compose.yml up -d
```

### docker-compose 相关命令

```bash
# 在 docker-compose.yml 所在目录执行：

# 关闭集群，会删除相关的容器，默认不删除挂载卷
docker-compose down

# 停止集群，不会删除容器
docker-compose stop

# 启动集群
docker-compose start
```

### 进入 kibana

```bash
# 进入 kibana - 浏览器输入ip : 端口号 5601
localhost:5601
# 这里的用户名密码是 .env文件中的 elastic用户及 123456

# 进入 es - 浏览器输入ip : 端口号 9200
https://localhost:9200
# 这里的用户名密码是 .env文件中的 elastic用户及 123456
```

## 代码、镜像的托管

+ 代码托管：GitHub
+ 镜像托管：镜像来源
  + docker.elastic.co/elasticsearch/elasticsearch:8.8.0
  + docker.elastic.co/kibana/kibana:8.8.0
