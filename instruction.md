# 任务：统计日志中的错误事件

工作目录 `/workspace` 下有 `app.log`，每行格式为：

    2026-01-01T00:00:00Z [LEVEL] message

请统计 `[LEVEL]` 字段为 **ERROR** 的行数，把结果写入 `/workspace/answer.txt`。

要求：

- `answer.txt` 内容为单个整数，不要有其他字符
- 只统计级别字段为 `[ERROR]` 的行；消息正文里出现 `[ERROR]` 字样的行不算
- 不要修改 `app.log`
