# Spock — Agent Documentation

## Overview

Spock is a Dockerized Hermes Agent instance specialized for **blockchain development, smart contract engineering, and crypto operations**. It runs in an isolated container with a curated set of Web3 and developer tools. Spock is designed for on-chain interaction, contract deployment, auditing, and DeFi workflows.

---

## Runtime Environment

| Property | Value |
|---|---|
| Deployment | Docker container |
| Container Name | `hermes-spock` |
| Image Size | ~5.9 GB |
| Base Image | Ubuntu 24.04 |
| Memory Limit | 1 GB |
| Swap Limit | 2 GB |
| Runtime | `runc` (default) |

---

## Model Configuration

| Property | Value |
|---|---|
| Primary Provider | NVIDIA NIM |
| Primary Model | `deepseek-v4-flash` |
| Fallback Provider | OpenRouter |
| Fallback Model | Configurable (routed automatically) |

The primary model is chosen for its strong performance on code generation and reasoning tasks common in smart contract development. The OpenRouter fallback ensures availability during NIM outages or rate-limit events.

---

## Agent Parameters

| Parameter | Value | Notes |
|---|---|---|
| `max_turns` | 45 | Sufficient for multi-step contract workflows |
| `compression` | `true` | Context compression enabled to maximize effective context window |
| `terminal_timeout` | 180s | For long-running forge builds, tests, and chain interactions |

---

## Toolsets

Spock operates with a focused set of toolsets:

- **terminal** — Shell command execution (180s timeout for long blockchain operations)
- **file** — File read, write, and patch operations
- **browser** — Web browsing for docs, explorers, and API lookups

No search toolset — Spock relies on terminal-based search tools (`grep`, `find`) within the container.

---

## Installed Tools

### Blockchain / Web3

| Tool | Version / Notes | Purpose |
|---|---|---|
| **Foundry** (`forge`, `cast`, `anvil`) | Latest stable | Solidity compilation, testing, deployment, chain interaction, local fork |
| **ethers.js** | v6 | JavaScript library for Ethereum interaction (scripting, contract calls) |
| **Solana web3.js** | Latest | JavaScript SDK for Solana program interaction and transaction construction |

### Developer Tools

| Tool | Purpose |
|---|---|
| **GitHub CLI** (`gh`) | Repository management, PR creation, issue tracking, Gist uploads |
| **Himalaya** | Terminal-based email client for notifications and report delivery |
| **Codex CLI** | AI-assisted code generation and editing within the container |

---

## Docker Configuration

### Volumes

| Host Volume | Container Mount | Purpose |
|---|---|---|
| `spock-workspace` | `/workspace` | Project files, contracts, artifacts — persists across container restarts |
| `spock-hermes` | `/root/.hermes` | Hermes Agent config, memory, SOUL.md, skills — persists agent state |

Both volumes are named Docker volumes managed by the Docker daemon.

### Environment Variables

| Variable | Required | Description |
|---|---|---|
| `NVIDIA_API_KEY` | Yes | API key for NVIDIA NIM (primary model provider) |
| `OPENROUTER_API_KEY` | Yes | API key for OpenRouter (fallback model provider) |
| `TELEGRAM_BOT_TOKEN` | Yes | Telegram bot token for gateway communication |
| `GATEWAY_ALLOW_ALL_USERS` | No | Set to `true` to allow any Telegram user to interact with the agent |

### Example Run Command

```bash
docker run -d \
  --name hermes-spock \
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

---

## Memory

- **Status:** Enabled
- **Storage:** Persisted via the `spock-hermes` volume at `/root/.hermes/memory/`
- **Behavior:** Spock retains context about deployed contracts, wallet addresses, project state, and user preferences across container restarts

---

## Compression

Context compression is **enabled**. When the conversation history approaches the model's context window limit, older messages are summarized and compressed. This allows Spock to work through extended multi-step workflows (compile → test → deploy → verify) without exhausting the context budget.

- **Trigger:** Automatic when context exceeds threshold
- **Method:** Summarization of older turns, preserving recent tool outputs
- **Trade-off:** Older details may be lossy; critical state should be persisted to files in `/workspace`

---

## Configuration Summary

```yaml
# /root/.hermes/config.yaml (Spock - inside container)

agent:
  name: spock
  max_turns: 45
  terminal_timeout: 180
  compression: true

model:
  provider: nvidia_nim
  model: deepseek-v4-flash
  fallback:
    provider: openrouter

toolsets:
  - terminal
  - file
  - browser

memory:
  enabled: true
  path: /root/.hermes/memory/

tools:
  foundry: true
  ethers_js: v6
  solana_web3: true
  gh_cli: true
  himalaya: true
  codex_cli: true
```
