#!/bin/bash
set -e
# 在 ES 自动生成的 elasticsearch.yml 中追加禁用 system_call_filter 的配置
# 等待 elasticsearch.yml 生成（由原始 entrypoint生成）
# 我们直接在这里写入配置，然后调用原始 entrypoint

# 先让原始 entrypoint生成配置（不启动 ES）
# 原始入口脚本位置
ORIGINAL_ENTRYPOINT="/usr/local/bin/docker-entrypoint.sh"

# 方法：直接写入 elasticsearch.yml
# 原始 entrypoint会处理 environment 中的 "- key=value" 并写入 elasticsearch.yml
# 我们在它基础上追加配置
# 但更简单的方法：直接通过 ES_JAVA_OPTS 传递 JVM 参数

# 实际上 ES_JAVA_OPTS 是对的，但格式要注意
# 我们可以通过在 elasticsearch.yml 中写入配置来禁用检查
# 由于我们无法预测原始 entrypoint 何时写入文件，
# 改用：在调用原始 entrypoint 之前，先写入我们的配置

# 更好的方法：用 exec 调用原始 entrypoint，让它正常处理
# 但在它处理完 environment 变量后、启动 ES 前，修改 elasticsearch.yml

# 最简单的方案：直接设置 ES_JAVA_OPTS 环境变量（原始 entrypoint 会把它传给 ES）
export ES_JAVA_OPTS="${ES_JAVA_OPTS} -Des.bootstrap.system_call_filter=false"

echo "==> 自定义 entrypoint：设置 ES_JAVA_OPTS=-Des.bootstrap.system_call_filter=false"

# 调用原始 entrypoint
exec /usr/local/bin/docker-entrypoint.sh "$@"
