# Isaac — Agent Documentation

## Overview

Isaac is a Dockerized Hermes Agent instance configured as a **lightweight, chat-only bridge agent**. It connects Telegram and WhatsApp, providing a minimal conversational interface with no tool access. Isaac is optimized for low resource usage and fast response times, serving as a simple chat relay between platforms.

---

## Runtime Environment

| Property | Value |
|---|---|
| Deployment | Docker container |
| Container Name | `hermes-isaac` |
| Image Size | ~5 GB |
| Base Image | Ubuntu 24.04 |
| Memory Limit | 512 MB |
| Swap Limit | 1 GB |
| Runtime | `runc` (default) |
| Node.js | v20 (required for WhatsApp bridge) |

---

## Model Configuration

| Property | Value |
|---|---|
| Primary Provider | NVIDIA NIM |
| Primary Model | `llama-3.3-70b` |
| Fallback Provider | OpenRouter |
| Fallback Model | Configurable (routed automatically) |

The `llama-3.3-70b` model is selected for its strong conversational quality at a reasonable cost/latency point. Since Isaac performs no tool calls, the model only needs to handle natural language generation.

---

## Agent Parameters

| Parameter | Value | Notes |
|---|---|---|
| `max_turns` | 2 | Chat-only — user message → LLM response, no multi-turn tool loops |
| `toolsets` | `[]` (empty) | No tool access whatsoever |
| `skip_context_files` | `true` | No context files loaded into the system prompt — minimizes prompt size and latency |

---

## Toolsets

**None.** Isaac has an empty toolset array. The agent cannot execute terminal commands, read/write files, browse the web, or perform any tool-based actions. It operates purely as a conversational relay.

---

## Memory

- **Status:** Disabled
- Isaac does not persist any conversation history, user profiles, or learned information between sessions.
- Each conversation starts with a clean slate.
- This design keeps resource usage minimal and avoids data accumulation on the lightweight container.

---

## Speech Processing

### Speech-to-Text (STT)

- **Engine:** OpenAI Whisper (local, inside container)
- **Model Size:** `tiny`
- **Purpose:** Transcribes incoming voice messages from Telegram/WhatsApp users
- **Resource Impact:** Minimal — the `tiny` model requires ~39 MB of RAM

### Text-to-Speech (TTS)

- **Engine:** Microsoft Edge TTS (local, inside container)
- **Purpose:** Generates voice replies when users send voice messages or request audio output
- **Output:** ogg format for Telegram voice bubbles

---

## WhatsApp Bridge

Isaac includes a WhatsApp bridge for bidirectional communication between Telegram and WhatsApp.

### Implementation

- **Library:** Baileys (WhatsApp Web API)
- **Runtime:** Node.js 20
- **Architecture:** A Node.js process runs alongside the Hermes Agent inside the container, handling WhatsApp connection state and message relay

### Configuration

The WhatsApp bridge is controlled via environment variables:

| Variable | Description |
|---|---|
| `WHATSAPP_ENABLED` | Set to `true` to activate the WhatsApp bridge. When `false` or unset, Isaac operates as Telegram-only. |
| `WHATSAPP_DM_POLICY` | Controls how Isaac handles incoming WhatsApp direct messages. Common values: `allow_all`, `whitelist`, `block` |

### WhatsApp Session State

- Baileys session data is stored in `/root/.hermes/whatsapp-session/`
- This directory should be persisted via a Docker volume to avoid re-pairing on restart
- Pairing is done via QR code scan on first launch

---

## Docker Configuration

### Environment Variables

| Variable | Required | Description |
|---|---|---|
| `NVIDIA_API_KEY` | Yes | API key for NVIDIA NIM (primary model provider) |
| `OPENROUTER_API_KEY` | Yes | API key for OpenRouter (fallback model provider) |
| `TELEGRAM_BOT_TOKEN` | Yes | Telegram bot token for gateway communication |
| `GATEWAY_ALLOW_ALL_USERS` | No | Set to `true` to allow any Telegram user to interact with the agent |
| `WHATSAPP_ENABLED` | No | Set to `true` to enable the WhatsApp bridge |
| `WHATSAPP_DM_POLICY` | No | WhatsApp DM handling policy (default: `block`) |

### Example Run Command

```bash
docker run -d \
  --name hermes-isaac \
  --memory=512m \
  --memory-swap=1g \
  -e NVIDIA_API_KEY="nvapi-..." \
  -e OPENROUTER_API_KEY="sk-or-..." \
  -e TELEGRAM_BOT_TOKEN="123456:ABC-DEF..." \
  -e GATEWAY_ALLOW_ALL_USERS="true" \
  -e WHATSAPP_ENABLED="true" \
  -e WHATSAPP_DM_POLICY="allow_all" \
  -v isaac-hermes:/root/.hermes \
  hermes-isaac:latest
```

---

## Resource Considerations

Isaac is designed for minimal footprint:

- **512 MB RAM** is sufficient because there are no tool executions, no large file operations, and no complex multi-turn reasoning chains
- **1 GB swap** provides a safety buffer for the Whisper + Edge TTS processes
- The `tiny` Whisper model keeps STT memory usage under 100 MB
- Node.js 20 for the WhatsApp bridge adds ~50–80 MB baseline
- Total expected memory usage: 300–450 MB under normal load

---

## Configuration Summary

```yaml
# /root/.hermes/config.yaml (Isaac - inside container)

agent:
  name: isaac
  max_turns: 2
  skip_context_files: true

model:
  provider: nvidia_nim
  model: llama-3.3-70b
  fallback:
    provider: openrouter

toolsets: []

memory:
  enabled: false

stt:
  engine: whisper
  model: tiny
  local: true

tts:
  engine: edge
  local: true

whatsapp:
  enabled: env:WHATSAPP_ENABLED
  dm_policy: env:WHATSAPP_DM_POLICY
  library: baileys
  node_version: 20
```
