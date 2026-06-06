规划1个容器：

```bash
# docker run 单机版
docker run -d \
  --name redis \
  --network=my_network_v2 \
  --ip=192.10.6.89 \
  -p 6379:6379 \
  -v redis_data:/data \
  -v redis_conf:/etc/redis/redis.conf \
  redis:7.2.4 \
  redis-server /etc/redis/redis.conf \
  --appendonly yes \
  --requirepass 123456
```

