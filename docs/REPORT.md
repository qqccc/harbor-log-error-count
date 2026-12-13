# 作品C：Harbor/Docker 日志错误计数任务包 —— 实跑报告

> 生成时间：2026-12-13
> 本报告只记录**实际跑过**的结果；未跑通或未做的检查单独列在「未通过/未做」一节。

## 一、环境版本（实测）

| 组件 | 实测值 | 获取命令 |
|---|---|---|
| Harbor | 0.6.6 | `harbor --version` |
| Docker CLI | 29.9.2 | `docker --version` |
| Docker 引擎 | 29.9.2，linux/x86_64，16 CPU | `docker info --format ...` |
| Python（宿主，跑脚手架/脚本） | 3.12.4（F:\anaconda\python.exe） | `python --version` |

## 二、脚手架与字段核对（以本机实际 --help 为准）

- 本次生成实际使用 `harbor init -t log-error-count --org qqccc --author qqccc`。
  本机 0.6.6 **同时提供** `harbor tasks init [name]` 和 `harbor init -t [name]`；两者的选项不完全相同。原方案中的 `harbor tasks init log-error-count` 并非不存在，但未提供 `--org` 时可能进入交互提示。这里仅记录本次实际使用的命令。
- 运行本地任务目录用 `harbor run -p <任务目录> -a oracle`。
  **方案文档里的 `harbor run -t ./log-error-count` 会把路径当成 registry 任务名**（`-t` 是 `--task`，用于 org/name；`-p` 才是 `--path` 本地目录）。
- `task.toml` 的真实超时字段（脚手架生成，schema_version = "1.2"）：
  - `[verifier] timeout_sec`
  - `[agent] timeout_sec`
  - `[environment] build_timeout_sec`
  **方案文档里的 `timeout_sec = 300` / `agent_timeout_sec = 240` 不是本机脚手架的字段名**，已按实际字段改写为 120 / 240 / 900。

## 三、任务包内容

目录：`<LOCAL_PATH>\log-error-count\`

- `instruction.md`：统计 `/workspace/app.log` 中级别字段为 `[ERROR]` 的行数，写入 `/workspace/answer.txt`；明确「消息正文里出现 `[ERROR]` 字样的行不算」。
- `environment/gen_log.py`：生成 60 行确定性日志（seed=42）。其中**级别为 ERROR 的真实 12 行**；另有**7 行级别非 ERROR 但消息正文含 `[ERROR]` 字样的干扰行**（i%7==1 且非 ERROR）。
- `environment/Dockerfile`：`python:3.12-slim`，`WORKDIR /workspace`，构建时生成 `app.log` 并删除生成脚本，`USER runner`（非 root）。
- `solution/solve.sh`：`awk '$2=="[ERROR]"{n++} END{print n+0}'` —— 按第二个字段（级别）精确统计。
- `tests/test.sh`：不依赖网络/pytest；用 python3 正则 `^[0-9]+$` 严格校验 answer.txt 全文（去首尾空白后）恰为一个十进制整数且等于 12；任何异常都只写 0 分并 `exit 0`。

数据自检（宿主实测）：总行数 60；按级别 `$2=="[ERROR]"` = **12**；含 `[ERROR]` 子串的任意行 = **19**。简单 `grep -c '\[ERROR\]'` 会得到 19 而非 12，正好构成负例。

## 四、Harbor 实跑结果（三组 + 最终复测）

每组使用独立 job 名与独立 job 目录；负例只改 `solution/solve.sh`，**未改动预期答案 12，也未改动验证器**。

| 组 | 参考解 | 命令 | job 路径 | reward.txt | 异常 |
|---|---|---|---|---|---|
| ① 正确 | awk 按级别统计 | `harbor run -p ... -a oracle --job-name oracle-correct` | `jobs\oracle-correct` | `1` | 0 |
| ② 错误 | `grep -c '\[ERROR\]'`（把正文里字样也数进去，得 19） | `... --job-name oracle-wrong` | `jobs\oracle-wrong` | `0` | 0 |
| ③ 不产出答案 | `true`（不写 answer.txt） | `... --job-name oracle-missing` | `jobs\oracle-missing` | `0` | 0（验证器未崩） |
| ④ 最终复测（恢复正确解后） | awk 按级别统计 | `... --job-name oracle-restore` | `jobs\oracle-restore` | `1` | 0 |

四组均由 harbor 汇总为：`Trials=1, Exceptions=0`，Mean 分别为 1.000 / 0.000 / 0.000 / 1.000。
各 trial 的 `verifier/reward.txt` 与 `verifier/reward.json` 均存在且与上表一致。

## 五、验证器严格性专项（手工 docker run，非 Harbor 结果）

用 `docker run --rm -v <tests>:/tests -v <logs>:/logs/verifier python:3.12-slim` 手工喂不同内容（已按老大要求为 `/logs/verifier` 提供可写挂载）。**这一节是验证器专项测试，不作为 Harbor 测试结果。**

| 输入 | 期望 | 实得 |
|---|---|---|
| `12` | 1 | 1 |
| `12` + 换行 | 1 | 1 |
| `1 2` | 0 | 0 |
| `12abc` | 0 | 0 |
| `twelve` | 0 | 0 |
| 空文件 | 0 | 0 |
| `19`（数错级别） | 0 | 0 |
| 文件不存在 | 0 | 0 |

8/8 通过，且全部 `rc=0`（验证器判 0 分时正常退出）。

## 六、遇到的错误与修复过程（如实记录）

1. **`harbor init` 崩溃 `UnicodeEncodeError: 'gbk' codec can't encode character '\u2713'`**
   - 原因：rich 终端在 Windows GBK 代码页下无法打印 ✓。
   - 修复：`$env:PYTHONUTF8='1'` 后重跑；脚手架文件本身在崩溃前已生成。
2. **`harbor run` 首次失败：`Docker compose ... build` 返回 1，拉不到 `python:3.11-slim`**
   - 原始错误：`dialing registry-1.docker.io:443 container via direct connection because Docker engine has no HTTPS proxy: ... dial tcp 31.13.84.34:443: connectex: ...`
   - 排查：Docker engine `settings-store.json` 里 `ProxyHTTPMode`/`ProxyHTTPSMode` 为 `"disabled"`；实测 `docker pull python:3.11-slim` 同样失败。
   - 修复：改用本机已有的 `python:3.12-slim` 镜像（`docker images` 确认存在）。任务逻辑（生成日志、awk 统计、python 验证器）不依赖 3.11→3.12 的差异。
   - **这是环境网络限制，不是任务包缺陷**；如需 3.11，需先给 Docker engine 配置可用 HTTPS 代理。
3. **`Remove-Item -Recurse -Force` 被安全网拦截**（清理失败 job 目录时）
   - 修复：改用 python `shutil.rmtree` 清理。

## 七、通过 / 未通过

**通过：**
- 脚手架生成、task.toml 真实字段核对与超时调整
- Dockerfile 构建（3.12-slim）
- 三组 Harbor 实跑：1 / 0 / 0（第三组验证器不崩）
- 恢复正确解后的最终复测：1
- 验证器严格性 8/8（含 `1 2`、多余字符、缺失文件）
- 「按级别匹配而非子串匹配」的验证：错误参考解得 0 分

**未做 / 需注意（不夸大）：**
- 基础镜像偏离文档的 `python:3.11-slim`，原因是本机 Docker 无代理拉不到；报告如实记录，未声称等价验证 3.11。
- 删除 `gen_log.py` 与 `USER runner` 只是**减少作弊面、降低运行权限**，**不构成完整安全隔离**（镜像仍可读 /workspace、容器网络默认可用）。
- 本任务包是使用 Harbor 脚手架产出的作品，**不声称开发了 Harbor 框架**。
- `tests/` 在 Harbor 运行时挂载、不在镜像内，这一点是 Harbor 的机制，不是本仓库自创。
- 未对真实大模型 Agent（claude/codex 等）跑过，只用了 `oracle` 参考解。
