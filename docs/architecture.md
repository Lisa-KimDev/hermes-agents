# Architecture

## Overview

The Hermes Multi-Agent Platform runs three independent Hermes Agent instances on a single Ubuntu server. Each agent has its own Telegram bot, configuration, memory store, and runtime isolation level.

## Topology

```
┌──────────────────────────────────────────────────────────────────────┐
│                         Ubuntu Server (22.04+)                       │
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────────┐ │
│  │                      Native Runtime (systemd)                   │ │
│  │  ┌───────────────────────────────────────────────────────────┐  │ │
│  │  │  Lisa  ·  @lisa_hermes_bot                                │  │ │
│  │  │  Config: configs/lisa/config.yaml                         │  │ │
│  │  │  Memory: ~/.hermes/lisa/                                  │  │ │
│  │  │  Tools: Google Workspace, Email, Browser, Filesystem      │  │ │
│  │  └───────────────────────────────────────────────────────────┘  │ │
│  └─────────────────────────────────────────────────────────────────┘ │
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────────┐ │
│  │                    Docker Engine                                │ │
│  │  ┌────────────────────┐  ┌────────────────────┐                │ │
│  │  │  Spock Container   │  │  Isaac Container   │                │ │
│  │  │  @spock_hermes_bot │  │  @isaac_hermes_bot │                │ │
│  │  │  Mem: 1GB limit    │  │  Mem: 1GB limit    │                │ │
│  │  │  Vol: spock-memory │  │  Vol: isaac-memory │                │ │
│  │  └────────────────────┘  └────────────────────┘                │ │
│  └─────────────────────────────────────────────────────────────────┘ │
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────────┐ │
│  │                    Shared Infrastructure                        │ │
│  │  • NVIDIA NIM API key (env: NVIDIA_API_KEY)                    │ │
│  │  • OpenRouter API key (env: OPENROUTER_API_KEY)                │ │
│  │  • Supabase (localhost-only access)                            │ │
│  │  • fail2ban (SSH protection)                                   │ │
│  └─────────────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────────────┘
```

## Agent Runtimes

### Lisa — Native

Lisa runs as a **native process** managed by **systemd**. This provides:

- **Lowest latency** — direct access to filesystem, browser, and local tools without container overhead.
- **Google Workspace OAuth** — persistent token files on disk for Gmail, Calendar, Drive.
- **Full tool access** — all Hermes Agent tools available including browser automation and file operations.
- **Service file:** `/etc/systemd/system/hermes-lisa.service`

```ini
[Unit]
Description=Hermes Agent - Lisa
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=hermes
WorkingDirectory=/home/hermes
ExecStart=/usr/local/bin/hermes-agent --config /opt/hermes-agents/configs/lisa/config.yaml
Restart=on-failure
RestartSec=10
Environment=NVIDIA_API_KEY=${NVIDIA_API_KEY}
Environment=OPENROUTER_API_KEY=${OPENROUTER_API_KEY}
Environment=TELEGRAM_BOT_TOKEN=${LISA_BOT_TOKEN}

[Install]
WantedBy=multi-user.target
```

### Spock & Isaac — Docker Containers

Spock and Isaac run in **isolated Docker containers** with:

- **Resource limits** — 1 GB memory cap per container (`--memory=1g`).
- **Persistent volumes** — conversation history and memory survive container restarts.
- **Network isolation** — only outbound HTTPS (443) and Telegram API access required.
- **Independent configs** — each container mounts its own `config.yaml`.

#### Volume Mounts

```
spock-memory → /home/hermes/.hermes/    (Spock's memory directory)
isaac-memory → /home/hermes/.hermes/    (Isaac's memory directory)
```

## Session Management

Each agent manages sessions independently using two file formats:

### JSONL — Conversation Log

Append-only log of every message exchange. One line per message:

```jsonl
{"role":"user","content":"What's my portfolio worth?","timestamp":"2026-05-22T14:31:00Z"}
{"role":"assistant","content":"Your portfolio is currently worth $12,450.","timestamp":"2026-05-22T14:31:05Z","model":"meta/llama-3.1-405b-instruct"}
```

### JSON — Session State

Current session metadata, active context, and summary:

```json
{
  "session_id": "spock-2026-05-22-001",
  "started_at": "2026-05-22T14:30:00Z",
  "message_count": 42,
  "last_model": "meta/llama-3.1-405b-instruct",
  "summary": "Portfolio analysis and DeFi yield comparison"
}
```

### Session Lifecycle

1. **New conversation** → Agent creates a new JSONL file and JSON state file.
2. **Active conversation** → Messages append to JSONL; JSON state updates in place.
3. **Session ends** → Agent writes final summary to JSON; files remain on disk.
4. **Context window fills** → Agent summarizes older messages and truncates the JSONL.

## AI Provider Routing

```
Request Flow:
  User message → Agent → NVIDIA NIM (primary)
                            │
                            ├─ 200 OK → Return response
                            ├─ 429 Rate Limited → Retry (3x, exponential backoff)
                            └─ 5xx Error → Fall back to OpenRouter
                                                    │
                                                    ├─ 200 OK → Return response
                                                    └─ Error → Return error to user
```

Both providers share a common OpenAI-compatible API surface, so the agent switches seamlessly.

## Networking & Security

### iptables — DOCKER-USER Chain

Supabase ports are locked to **localhost only** to prevent external access from Docker containers or the public internet:

```bash
# Allow localhost access to Supabase
iptables -I DOCKER-USER -i lo -p tcp --dport 5432 -j ACCEPT   # PostgreSQL
iptables -I DOCKER-USER -i lo -p tcp --dport 8000 -j ACCEPT   # Supabase API
iptables -I DOCKER-USER -i lo -p tcp --dport 3000 -j ACCEPT   # Supabase Studio

# Drop all other access to Supabase ports
iptables -A DOCKER-USER -p tcp --dport 5432 -j DROP
iptables -A DOCKER-USER -p tcp --dport 8000 -j DROP
iptables -A DOCKER-USER -p tcp --dport 3000 -j DROP

# Persist rules
iptables-save > /etc/iptables/rules.v4
```

**Why DOCKER-USER?** This iptables chain is processed before Docker's own forwarding rules, ensuring our security policy is always enforced even if Docker restarts or recreates its chains.

### fail2ban — SSH Protection

```ini
# /etc/fail2ban/jail.local
[sshd]
enabled  = true
port     = ssh
filter   = sshd
logpath  = /var/log/auth.log
maxretry = 3
findtime = 600
bantime  = 3600
```

After 3 failed SSH login attempts within 10 minutes, the source IP is banned for 1 hour.

### Network Summary

| Port | Service | Access |
|------|---------|--------|
| 22 | SSH | Public (fail2ban protected) |
| 443 | Outbound HTTPS | All agents |
| 5432 | Supabase PostgreSQL | localhost only |
| 8000 | Supabase REST API | localhost only |
| 3000 | Supabase Studio | localhost only |

## Data Flow

```
Telegram User
    │
    ▼
Telegram Bot API (cloud)
    │
    ▼ (HTTPS webhook or polling)
┌───────────────────┐
│  Hermes Agent      │ ← Reads config.yaml
│  (Lisa/Spock/Isaac)│
└───────┬───────────┘
        │
        ├──► NVIDIA NIM API (https://integrate.api.nvidia.com)
        │         └── Model: meta/llama-3.1-405b-instruct (primary)
        │
        ├──► OpenRouter API (https://openrouter.ai/api/v1)
        │         └── Model: meta-llama/llama-3.1-405b-instruct (fallback)
        │
        ├──► Supabase (localhost:8000) — structured data queries
        │
        └──► Tool Execution (Google APIs, crypto, browser, etc.)
                  │
                  └──► Response back to Telegram user
```
