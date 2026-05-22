# Docker Agents — General Documentation

## Overview

Hermes Agent supports containerized deployments via Docker. Dockerized agents run in isolated containers with controlled resource limits, persistent volumes, and reproducible builds. This document covers the Dockerfile pattern, build process, runtime management, volume strategy, networking, and troubleshooting for all Docker-based Hermes agents.

---

## Dockerfile Pattern

All Hermes Agent Docker images follow the same layered build pattern for cache efficiency and reproducibility.

### Layer Structure

```
┌─────────────────────────────────┐
│  CMD (entrypoint)               │  ← Runtime command
├─────────────────────────────────┤
│  SOUL.md + config.yaml          │  ← Agent personality and configuration
├─────────────────────────────────┤
│  Specialty tools                │  ← Agent-specific tools (Foundry, Node.js, etc.)
├─────────────────────────────────┤
│  Hermes Agent                   │  ← Core Hermes Agent installation
├─────────────────────────────────┤
│  System dependencies            │  ← Python, pip, system libraries
├─────────────────────────────────┤
│  Ubuntu 24.04 (base)            │  ← Base OS layer
└─────────────────────────────────┘
```

### Example Dockerfile

```dockerfile
# Layer 1: Base OS
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

# Layer 2: System dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3.12 \
    python3.12-venv \
    python3-pip \
    git \
    curl \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Layer 3: Hermes Agent
RUN python3.12 -m venv /opt/hermes-venv
ENV PATH="/opt/hermes-venv/bin:$PATH"
RUN pip install --no-cache-dir hermes-agent

# Layer 4: Specialty tools (agent-specific)
# Example for Spock:
# RUN curl -L https://foundry.paradigm.xyz | bash && ~/.foundry/bin/foundryup
# RUN npm install -g ethers@6 solana-web3.js
# Example for Isaac:
# RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
# RUN apt-get install -y nodejs && npm install -g @whiskeysockets/baileys

# Layer 5: SOUL.md and configuration
COPY SOUL.md /root/.hermes/SOUL.md
COPY config.yaml /root/.hermes/config.yaml

# Layer 6: Entrypoint
CMD ["hermes-agent", "--config", "/root/.hermes/config.yaml"]
```

### Layer Caching

- The base OS and system dependency layers rarely change — they cache well
- The Hermes Agent layer only rebuilds when the package version changes
- Specialty tools layer is agent-specific and changes infrequently
- SOUL.md and config.yaml are the most frequently modified — they sit at the top

---

## Resource Allocation

### Memory Limits

Apply memory constraints via Docker run flags:

```bash
# Lightweight agent (e.g., Isaac)
--memory=512m --memory-swap=1g

# Standard agent (e.g., Spock)
--memory=1g --memory-swap=2g

# Heavy agent (if needed)
--memory=2g --memory-swap=4g
```

### CPU Limits

```bash
# Limit to 1 CPU core
--cpus=1.0

# Limit to 2 CPU cores
--cpus=2.0
```

### General Guidelines

- **512 MB RAM** — Chat-only agents with no tools, minimal STT/TTS
- **1 GB RAM** — Agents with terminal/file tools and moderate processing
- **2 GB RAM** — Agents with heavy tool usage, large model contexts, or compilation workloads
- Always set swap to at least 2× the memory limit to prevent OOM kills during spikes

---

## Volume Strategy

### Standard Volumes

All Dockerized agents use two persistent volumes:

| Volume Name | Container Path | Purpose |
|---|---|---|
| `<agent>-hermes` | `/root/.hermes` | Agent configuration, memory, SOUL.md, skills, session data |
| `<agent>-workspace` | `/workspace` | Working directory for project files, artifacts, and tool outputs |

### Volume Behavior

- **Named volumes** are preferred over bind mounts for portability
- Volumes persist across `docker stop` / `docker start` and `docker rm` (unless `--volumes` flag is used)
- The `/root/.hermes` volume preserves agent state including:
  - `config.yaml` — Agent configuration
  - `SOUL.md` — Personality definition
  - `memory/` — Persistent memory store
  - `skills/` — Loaded skills
  - `sessions/` — Active conversation sessions
- The `/workspace` volume preserves project files and tool outputs

### Volume Commands

```bash
# Create volumes
docker volume create spock-hermes
docker volume create spock-workspace

# Inspect volume contents
docker run --rm -v spock-hermes:/root/.hermes ubuntu ls -la /root/.hermes/

# Backup a volume
docker run --rm -v spock-hermes:/data -v $(pwd):/backup ubuntu tar czf /backup/spock-hermes.tar.gz -C /data .

# Restore a volume
docker run --rm -v spock-hermes:/data -v $(pwd):/backup ubuntu tar xzf /backup/spock-hermes.tar.gz -C /data
```

---

## Environment Variables

### Common Variables (All Docker Agents)

| Variable | Required | Description |
|---|---|---|
| `NVIDIA_API_KEY` | Yes | NVIDIA NIM API key for primary model access |
| `OPENROUTER_API_KEY` | Yes | OpenRouter API key for fallback model access |
| `TELEGRAM_BOT_TOKEN` | Yes | Telegram bot token for the gateway interface |
| `GATEWAY_ALLOW_ALL_USERS` | No | Set to `true` to permit any Telegram user to message the agent |

### Agent-Specific Variables

Individual agents may require additional environment variables (e.g., `WHATSAPP_ENABLED` for Isaac). These are documented in each agent's specific documentation file.

### Passing Environment Variables

```bash
# Inline
docker run -d -e NVIDIA_API_KEY="nvapi-..." ...

# Via env file
docker run -d --env-file ./spock.env ...

# Example env file (spock.env)
NVIDIA_API_KEY=nvapi-xxxx
OPENROUTER_API_KEY=sk-or-xxxx
TELEGRAM_BOT_TOKEN=123456:ABC-DEF
GATEWAY_ALLOW_ALL_USERS=true
```

---

## Build and Run Commands

### Building an Agent Image

```bash
# Standard build
docker build -t hermes-spock:latest ./spock/

# Build with no cache (force full rebuild)
docker build --no-cache -t hermes-spock:latest ./spock/

# Build with build arguments
docker build --build-arg HERMES_VERSION=1.2.0 -t hermes-spock:latest ./spock/
```

### Running an Agent

```bash
# Full run command with all flags
docker run -d \
  --name hermes-spock \
  --restart unless-stopped \
  --memory=1g \
  --memory-swap=2g \
  --cpus=1.0 \
  --env-file ./spock.env \
  -v spock-workspace:/workspace \
  -v spock-hermes:/root/.hermes \
  hermes-spock:latest

# With explicit environment variables instead of env file
docker run -d \
  --name hermes-spock \
  --restart unless-stopped \
  --memory=1g \
  --memory-swap=2g \
  -e NVIDIA_API_KEY="nvapi-..." \
  -e OPENROUTER_API_KEY="sk-or-..." \
  -e TELEGRAM_BOT_TOKEN="123456:ABC-DEF..." \
  -e GATEWAY_ALLOW_ALL_USERS="true" \
  -v spock-workspace:/workspace \
  -v spock-hermes:/root/.hermes \
  hermes-spock:latest
```

### Key Run Flags

| Flag | Purpose |
|---|---|
| `-d` | Run in detached mode (background) |
| `--name` | Assign a human-readable container name |
| `--restart unless-stopped` | Auto-restart on crash or host reboot (unless manually stopped) |
| `--memory` | Hard memory limit |
| `--memory-swap` | Total memory + swap limit |
| `--cpus` | CPU core limit |
| `--env-file` | Load environment variables from a file |
| `-e` | Set a single environment variable |
| `-v` | Mount a volume |

---

## Updating Agents

### Updating the Agent Configuration (SOUL.md, config.yaml)

Use `docker cp` to update files inside a running or stopped container, then restart:

```bash
# Copy updated config into the container
docker cp ./new-config.yaml hermes-spock:/root/.hermes/config.yaml
docker cp ./new-SOUL.md hermes-spock:/root/.hermes/SOUL.md

# Restart the container to pick up changes
docker restart hermes-spock
```

### Updating the Agent Software

```bash
# Rebuild the image with updated Hermes Agent version
docker build -t hermes-spock:latest ./spock/

# Stop and remove the old container
docker stop hermes-spock
docker rm hermes-spock

# Start a new container from the updated image (volumes persist)
docker run -d \
  --name hermes-spock \
  --restart unless-stopped \
  --memory=1g \
  --memory-swap=2g \
  --env-file ./spock.env \
  -v spock-workspace:/workspace \
  -v spock-hermes:/root/.hermes \
  hermes-spock:latest
```

### Zero-Downtime Updates

```bash
# Build new image with a version tag
docker build -t hermes-spock:1.3.0 ./spock/

# Start a new container alongside the old one
docker run -d \
  --name hermes-spock-v2 \
  --env-file ./spock.env \
  -v spock-workspace:/workspace \
  -v spock-hermes:/root/.hermes \
  hermes-spock:1.3.0

# Verify the new container is healthy
docker logs --tail 20 hermes-spock-v2

# Stop the old container
docker stop hermes-spock
docker rm hermes-spock

# Rename the new container
docker rename hermes-spock-v2 hermes-spock
```

---

## Viewing Logs

### Live Log Streaming

```bash
# Follow logs in real time
docker logs -f hermes-spock

# Follow with timestamps
docker logs -f -t hermes-spock

# Show last N lines
docker logs --tail 100 hermes-spock

# Show logs since a specific time
docker logs --since "2025-01-15T10:00:00" hermes-spock
docker logs --since 30m hermes-spock
```

### Log Analysis

```bash
# Search logs for errors
docker logs hermes-spock 2>&1 | grep -i "error"

# Count error occurrences
docker logs hermes-spock 2>&1 | grep -ci "error"

# Export logs to file
docker logs hermes-spock > spock-logs.txt 2>&1
```

### Log Rotation

Docker captures stdout/stderr from the container process. To prevent unbounded log growth:

```bash
# Run with log driver limits
docker run -d \
  --name hermes-spock \
  --log-driver json-file \
  --log-opt max-size=10m \
  --log-opt max-file=3 \
  ...
```

This retains at most 3 log files of 10 MB each (30 MB total).

---

## Debugging Stuck Agents

### Symptom: Agent Stops Responding

**1. Check container status:**

```bash
docker ps -a --filter name=hermes-spock
```

Look for the status column. If it shows `Restarting`, the container is crash-looping.

**2. Check recent logs:**

```bash
docker logs --tail 50 hermes-spock
```

Look for Python tracebacks, OOM killer messages, or connection errors.

### Session Bloat

Agents accumulate session data over time. If an agent becomes slow or unresponsive:

**Symptoms:**
- Increasing response latency
- High memory usage in `docker stats`
- `disk_quota_exceeded` or filesystem errors in logs

**Fix:**

```bash
# Check session directory size
docker exec hermes-spock du -sh /root/.hermes/sessions/

# List sessions sorted by size
docker exec hermes-spock find /root/.hermes/sessions/ -type f -name "*.json" -exec ls -lh {} \;

# Remove old sessions (stop agent first)
docker stop hermes-spock
docker run --rm -v spock-hermes:/root/.hermes ubuntu \
  find /root/.hermes/sessions/ -type f -mtime +7 -delete
docker start hermes-spock
```

### Rate Limits

Model provider rate limits cause agents to stall with 429 errors.

**Symptoms:**
- `429 Too Many Requests` in logs
- `rate_limit_exceeded` errors
- Agent processes input but never responds

**Fix:**

1. Wait for the rate limit window to reset (typically 1 minute for NVIDIA NIM, varies for OpenRouter)
2. If persistent, switch to the fallback provider by updating `config.yaml`
3. For NVIDIA NIM, check the API dashboard for quota status

```bash
# Check for rate limit errors
docker logs hermes-spock 2>&1 | grep -i "429\|rate.limit"
```

### Out of Memory (OOM)

**Symptoms:**
- Container exits with code 137
- `Killed` message in logs
- `docker inspect` shows `OOMKilled: true`

**Fix:**

```bash
# Increase memory limits
docker update --memory=2g --memory-swap=4g hermes-spock

# Or recreate with higher limits
docker stop hermes-spock && docker rm hermes-spock
docker run -d \
  --name hermes-spock \
  --memory=2g \
  --memory-swap=4g \
  ...
```

### Interactive Debugging

```bash
# Get a shell inside a running container
docker exec -it hermes-spock /bin/bash

# Check running processes
docker exec hermes-spock ps aux

# Check memory usage
docker exec hermes-spock free -h

# Check disk usage
docker exec hermes-spock df -h

# Test model connectivity from inside the container
docker exec hermes-spock curl -s https://integrate.api.nvidia.com/v1/models \
  -H "Authorization: Bearer $NVIDIA_API_KEY"
```

---

## Container Networking

### Default Networking

Docker containers use the **bridge** network by default. Each container gets its own IP address and can make outbound connections to the internet (for API calls).

```bash
# Inspect container network
docker inspect hermes-spock --format '{{.NetworkSettings.IPAddress}}'
```

### Outbound Connectivity

Agents require outbound access to:

| Endpoint | Purpose |
|---|---|
| `integrate.api.nvidia.com` | NVIDIA NIM API (primary model) |
| `openrouter.ai` | OpenRouter API (fallback model) |
| `api.telegram.org` | Telegram Bot API (gateway) |
| Various | Tool-dependent (GitHub, npm, PyPI, etc.) |

### Network Restrictions

To restrict an agent's network access:

```bash
# Run with no external network (internal only)
docker run -d --network none ...

# Use a custom network with specific DNS
docker network create --driver bridge \
  --opt com.docker.network.bridge.enable_icc=true \
  agent-network

docker run -d --network agent-network ...
```

### Inter-Container Communication

If multiple agents need to communicate:

```bash
# Create a shared network
docker network create hermes-net

# Connect containers to it
docker network connect hermes-net hermes-spock
docker network connect hermes-net hermes-isaac

# Containers can now reach each other by name
# e.g., hermes-isaac can curl http://hermes-spock:8080
```

### Port Exposure

Hermes agents typically do not expose inbound ports (they use outbound polling/websockets for Telegram). If an agent runs a local service (e.g., Anvil for Spock):

```bash
# Expose Anvil's RPC port
docker run -d \
  -p 8545:8545 \
  ...
```

---

## Quick Reference

### Lifecycle Commands

```bash
docker build -t hermes-<name>:latest ./<name>/    # Build
docker run -d --name hermes-<name> ...             # Start
docker stop hermes-<name>                          # Stop
docker start hermes-<name>                         # Start (existing)
docker restart hermes-<name>                       # Restart
docker rm hermes-<name>                            # Remove container
docker rmi hermes-<name>:latest                    # Remove image
```

### Inspection Commands

```bash
docker ps                                          # List running containers
docker ps -a                                       # List all containers
docker logs -f hermes-<name>                       # Stream logs
docker stats hermes-<name>                         # Resource usage
docker inspect hermes-<name>                       # Full config
docker exec -it hermes-<name> /bin/bash            # Interactive shell
```
