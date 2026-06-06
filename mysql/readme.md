规划2个容器：

```bash
# mysql8.0
# 指定 ip，需要与刚刚创建的docker虚拟网络在同一个网段内
docker run -d \
  --name mysql80 \
  --privileged=true \
  --network=my_network_v2 \
  --ip=192.10.6.88 \
  -p 3306:3306 \
  -v mysql80_data:/var/lib/mysql \
  -v mysql80_conf:/etc/mysql/conf.d \
  -v mysql80_logs:/logs \
  -e MYSQL_ROOT_PASSWORD="123456" \
  -e TZ=Asia/Shanghai mysql:8.0.36
  
  # mysql5.7
  # 使用ip=192.10.6.87
```

