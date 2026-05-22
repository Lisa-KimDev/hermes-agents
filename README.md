# Hermes Multi-Agent Platform

A production-grade multi-agent setup running [Hermes Agent](https://github.com/NousResearch/hermes-agent) on a single Ubuntu server. Three independent AI agents — **Lisa Kim**, **Spock**, and **Isaac** — each with their own Telegram bot, persistent memory, and isolated runtime environment.

```
                          ┌─────────────────────────────────────┐
                          │          Ubuntu Server               │
                          │                                      │
  ┌──────────┐            │  ┌──────────┐ ┌──────────┐ ┌──────┐ │
  │ Telegram │◄──────────►│  │   Lisa   │ │  Spock   │ │Isaac │ │
  │  Users   │            │  │ (native) │ │ (Docker) │ │(Dck) │ │
  └──────────┘            │  └────┬─────┘ └────┬─────┘ └──┬───┘ │
                          │       │            │           │     │
                          │  ┌────▼────────────▼───────────▼───┐ │
                          │  │    NVIDIA NIM (shared, free)     │ │
                          │  │    OpenRouter (fallback)         │ │
                          │  └─────────────────────────────────┘ │
                          │                                      │
                          │  ┌──────────────────────────────────┐│
                          │  │ Supabase │ Docker Volumes │ PWAs ││
                          │  │(locked)  │ (memory)      │(apps) ││
                          │  └──────────────────────────────────┘│
                          └─────────────────────────────────────┘
```

## The Three Agents

- **Lisa Kim** — Primary agent. Runs natively with full tool access: terminal, file, browser, web search, code execution, delegation, cron scheduling, persistent memory, skills, TTS, vision, Google Workspace (Gmail, Calendar, Drive, Docs, Sheets, Contacts), and email (IMAP/SMTP). Personality engine with 9 modes.
- **Spock** — Crypto/blockchain specialist. Docker container with Foundry (Solidity), ethers.js v6, Solana web3.js, GitHub CLI, Himalaya email, and Codex CLI. Tools: terminal, file, browser.
- **Isaac** — Chat-only companion. Docker container with zero tools and no persistent memory. Lightweight (512MB RAM). Optional WhatsApp bridge.

## Key Features

- **Multi-Agent Docker Orchestration** — Run multiple Hermes instances on one server with independent configs, memory, and Telegram bots
- **Persistent Memory** — Each agent maintains its own conversation history and long-term memory store
- **Google Workspace Integration** — Gmail, Calendar, Drive, Docs, Sheets, Contacts via OAuth2
- **Email Automation** — Read, draft, and send emails (Lisa via Google API, Spock via Himalaya IMAP/SMTP)
- **Crypto Toolchain** — Foundry, ethers.js v6, Solana web3.js for smart contract development and on-chain interactions
- **Supabase Backend** — Self-hosted PostgreSQL + Auth + Realtime + Storage, port-locked to localhost
- **PWA Applications** — Todo app, AI image generator, workspace manager — all with Supabase Auth
- **Remote Desktop** — XFCE4 + TigerVNC + noVNC for visual automation tasks
- **AI Provider Failover** — Primary NVIDIA NIM (free) with OpenRouter fallback and exponential backoff
- **Security Hardened** — fail2ban on SSH, iptables DOCKER-USER chain, secret redaction, RLS on all database tables

## Repository Structure

```
hermes-agents/
├── README.md                       # This file
├── LICENSE                         # MIT
├── .gitignore
├── docs/
│   ├── architecture.md             # Full system architecture and networking
│   ├── getting-started.md          # Step-by-step installation guide
│   ├── ai-providers.md             # NVIDIA NIM & OpenRouter configuration
│   ├── lisa-kim.md                 # Lisa agent configuration and capabilities
│   ├── spock.md                    # Spock agent configuration and tools
│   ├── isaac.md                    # Isaac agent configuration
│   ├── docker-agents.md            # Dockerfile patterns, builds, management
│   ├── google-workspace.md         # Gmail, Calendar, Drive, Docs, Sheets setup
│   ├── email.md                    # Himalaya IMAP/SMTP email integration
│   ├── telegram.md                 # Telegram bot setup and message flow
│   ├── supabase.md                 # Self-hosted Supabase schemas and RLS
│   ├── pwa-apps.md                 # PWA applications (Todo, Omnipresent, etc.)
│   ├── tools-and-skills.md         # Full tool and skill inventory
│   ├── remote-desktop.md           # XFCE4 + TigerVNC + noVNC setup
│   └── security.md                 # fail2ban, iptables, secret redaction
├── configs/
│   ├── lisa/
│   │   ├── config.yaml.example     # Lisa config template with comments
│   │   └── SOUL.md                 # Personality template
│   ├── spock/
│   │   ├── config.yaml.example     # Spock config template
│   │   └── SOUL.md                 # Personality template
│   └── isaac/
│       ├── config.yaml.example     # Isaac config template
│       └── SOUL.md                 # Personality template
└── docker/
    ├── spock.Dockerfile            # Spock container build
    ├── isaac.Dockerfile            # Isaac container build
    └── .env.example                # Environment variable template
```

## Prerequisites

- **OS:** Ubuntu 22.04 LTS or later
- **RAM:** 4 GB minimum (8 GB recommended for Supabase + multiple agents)
- **Docker:** Engine 24+ with Compose v2
- **API Keys:**
  - NVIDIA NIM — free at [build.nvidia.com](https://build.nvidia.com)
  - OpenRouter — free tier at [openrouter.ai](https://openrouter.ai)
  - Telegram Bot Tokens — one per agent via [@BotFather](https://t.me/BotFather)
- **Optional:** Google Workspace OAuth credentials, Supabase project

## Documentation

- [Architecture](docs/architecture.md) — System topology, networking, session management
- [Getting Started](docs/getting-started.md) — Full setup walkthrough
- [AI Providers](docs/ai-providers.md) — Provider routing, rate limits, fallback strategy
- [Lisa Kim](docs/lisa-kim.md) — Primary agent config and capabilities
- [Spock](docs/spock.md) — Crypto specialist config and tools
- [Isaac](docs/isaac.md) — Chat companion config
- [Docker Agents](docs/docker-agents.md) — Build, run, update, debug containers
- [Google Workspace](docs/google-workspace.md) — OAuth setup, Gmail/Calendar/Drive/Docs/Sheets
- [Email](docs/email.md) — Himalaya IMAP/SMTP integration
- [Telegram](docs/telegram.md) — Bot creation, message flow, features
- [Supabase](docs/supabase.md) — Tables, schemas, RLS policies
- [PWA Apps](docs/pwa-apps.md) — Todo, image generator, workspace manager
- [Tools & Skills](docs/tools-and-skills.md) — Full inventory per agent
- [Remote Desktop](docs/remote-desktop.md) — VNC setup for visual tasks
- [Security](docs/security.md) — fail2ban, iptables, secrets hygiene

## License

MIT — see [LICENSE](LICENSE). Hermes Agent itself is licensed separately at [github.com/NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent).
