#!/bin/bash
set -uo pipefail
# 按第二个字段（级别）精确统计，避免把消息正文里的 [ERROR] 字样算进来
awk '$2=="[ERROR]"{n++} END{print n+0}' /workspace/app.log > /workspace/answer.txt
