#!/bin/bash
set -u

mkdir -p /logs/verifier

ANSWER=/workspace/answer.txt
EXPECTED=12
score=0

if [ -f "$ANSWER" ]; then
    if python3 - "$ANSWER" "$EXPECTED" <<'PY'
import re
import sys

path, expected = sys.argv[1], sys.argv[2]

try:
    raw = open(path, "rb").read()
except OSError:
    sys.exit(1)

text = raw.decode("utf-8", "replace").strip()

# 严格：整个文件（去掉首尾空白）必须恰好是一个十进制整数
if not re.fullmatch(r"[0-9]+", text):
    sys.exit(1)

sys.exit(0 if int(text) == int(expected) else 1)
PY
    then
        score=1
    fi
fi

echo "$score" > /logs/verifier/reward.txt
printf '{"correctness": %s}\n' "$score" > /logs/verifier/reward.json
exit 0
