import random

random.seed(42)

lines = []
for i in range(60):
    level = "ERROR" if i % 5 == 0 else random.choice(["INFO", "WARN", "DEBUG"])
    message = f"message {i}"
    # 干扰项：消息正文里出现 [ERROR] 字样，但该行级别不是 ERROR
    if i % 7 == 1:
        message = f"{message} saw [ERROR] string in payload"
    lines.append(f"2026-01-01T00:{i:02d}:00Z [{level}] {message}")

print("\n".join(lines))
