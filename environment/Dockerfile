FROM python:3.12-slim

WORKDIR /workspace

COPY gen_log.py /tmp/gen_log.py
RUN python3 /tmp/gen_log.py > /workspace/app.log && rm /tmp/gen_log.py

RUN useradd -m -u 1000 runner && chown -R runner:runner /workspace
USER runner
