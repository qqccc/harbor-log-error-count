# Harbor Task: Level-Based Log Error Counting

A containerized Harbor task package that counts `[ERROR]` log lines by **level field** rather than by string occurrence, with a strict verifier and a four-run self-check.

## Task

The environment builds a deterministic 60-line `app.log` at image build time. Each line has the form:

```
2026-01-01T00:00:00Z [LEVEL] message
```

The agent must count lines whose level field is `[ERROR]` and write the count to `/workspace/answer.txt` as a single integer.

**The core design decision**: 7 of the 60 lines are *decoys* — their message body contains the literal text `[ERROR]`, but their level is `INFO` / `WARN` / `DEBUG`. A naive `grep -c '\[ERROR\]'` returns **19** (12 real + 7 decoys); counting the level field returns the correct **12**. This is what the verifier is built to distinguish.

## Structure

```
.
├── instruction.md            # task statement shown to the agent
├── task.toml                 # Harbor task config (schema_version 1.2)
├── environment/
│   ├── Dockerfile            # python:3.12-slim, generates app.log, non-root user
│   └── gen_log.py            # deterministic 60-line log generator (seed=42)
├── solution/
│   └── solve.sh              # reference solution: awk counts level field
├── tests/
│   └── test.sh               # verifier: strict single-integer check, writes reward
├── docs/
│   └── REPORT.md             # full run record, errors, and known limits
└── .gitignore
```

## Verification

Three groups plus a final re-run, each with its own job directory. The negative cases change **only** `solution/solve.sh`; the expected answer (12) and the verifier were not modified.

| Group | Reference solution | reward | Exceptions |
|---|---|---|---|
| ① correct | `awk '$2=="[ERROR]"'` (level-based) | 1 | 0 |
| ② wrong | `grep -c '\[ERROR\]'` (counts 19) | 0 | 0 |
| ③ no answer | `true` (writes no `answer.txt`) | 0 | 0 |
| ④ final re-run | `awk` level-based (restored) | 1 | 0 |

## Verifier strictness

The verifier accepts `answer.txt` only when the whole file (after stripping surrounding whitespace) matches `^[0-9]+$` and equals 12. It always exits 0 and writes a reward of 0 or 1.

| Input | reward |
|---|---|
| `12` | 1 |
| `12` + trailing newline | 1 |
| `1 2` | 0 |
| `12abc` | 0 |
| `twelve` | 0 |
| empty file | 0 |
| `19` | 0 |
| missing file | 0 |

These 8 cases were tested with a manual `docker run` (with a writable mount at `/logs/verifier`); they are **not** Harbor results and are excluded from the table above.

## Reproduce

```bash
harbor run -p . -a oracle
```

Run the same command after editing `solution/solve.sh` to observe the 0-reward cases; restore the reference solution afterwards.

## Known limits

- **Base image differs from the original plan**: `python:3.11-slim` was intended, but the local Docker engine had its HTTPS proxy disabled and could not pull it; `python:3.12-slim` was already present locally and was used instead. The task logic does not depend on 3.11-only features, but the two versions were **not** verified to be equivalent.

- Non-root execution and deleting the generator script at build time **reduce risk only**; they do not constitute isolation.

- `harbor check` was skipped because the API-key environment variable it requires is not configured in this environment.

- No real model agent was run; only the `oracle` reference solution was used.

## Environment

| Component | Version |
|---|---|
| Harbor | 0.6.6 |
| Docker CLI / engine | 29.9.2, linux/amd64, 16 CPUs |
| Host Python | 3.12.4 (Windows; set `PYTHONUTF8=1` to avoid GBK console errors) |
