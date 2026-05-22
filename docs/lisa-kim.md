# Lisa Kim — Agent Documentation

## Overview

Lisa Kim is the primary Hermes Agent instance, running **natively** on the host system (not Dockerized). She serves as the general-purpose assistant with the broadest configuration surface, full access to all toolsets, and a rich personality system. Lisa is designed for long-running, multi-turn conversations with deep context and persistent memory.

---

## Runtime Environment

| Property | Value |
|---|---|
| Deployment | Native (host OS) |
| Containerization | None |
| Working Directory | `/root` (default, configurable) |
| Process Management | systemd or direct invocation |

---

## Model Configuration

**Routing Strategy:** Configurable provider routing

Lisa uses the Hermes Agent configurable provider routing system. The active model and provider are determined at runtime by the routing configuration, allowing seamless switching between providers (NVIDIA NIM, OpenRouter, local models, etc.) without code changes.

- **Provider Priority:** Defined in the Hermes Agent routing configuration
- **Fallback:** Automatic failover to the next available provider in the routing chain
- **Context Window:** Determined by the selected model's native limit

### Example Routing Config

```yaml
routing:
  default:
    provider: nvidia_nim
    model: deepseek-v4-flash
  fallback:
    provider: openrouter
    model: anthropic/claude-sonnet-4
```

---

## Agent Parameters

| Parameter | Value | Notes |
|---|---|---|
| `max_turns` | 90 | High turn limit for extended workflows and complex multi-step tasks |
| `gateway_timeout` | 1800s (30 min) | Long timeout to accommodate complex operations |

---

## Toolsets

Lisa has **all toolsets** available with no restrictions:

- **terminal** — Shell command execution with foreground/background modes, PTY support
- **file** — `read_file`, `write_file`, `patch` for targeted file operations
- **search** — `search_files` for content and filename searches (ripgrep-backed)
- **browser** — Web browsing and content retrieval
- **process** — Background process management (list, poll, wait, kill, submit, close)

---

## Personality System

Lisa supports multiple personality modes that shape response style, tone, and verbosity. The active personality is loaded from `SOUL.md` into the system prompt at startup.

### Available Personalities

| Personality | Description |
|---|---|
| `helpful` | Default mode — balanced, informative, thorough |
| `concise` | Short, direct answers with minimal elaboration |
| `technical` | Engineering-focused, precise terminology, code-centric |
| `creative` | Imaginative, narrative-driven, expressive |
| `teacher` | Pedagogical, step-by-step explanations, analogies |
| `kawaii` | Cute, enthusiastic, emoji-rich, warm |
| `catgirl` | Playful catgirl persona with characteristic speech patterns |
| `pirate` | Swashbuckling pirate dialect and attitude |
| `shakespeare` | Early Modern English, dramatic and poetic |

### SOUL.md Loading

The personality definition lives at `~/.hermes/SOUL.md`. On startup, the agent reads this file and injects its content into the system prompt. To change personalities:

1. Edit `~/.hermes/SOUL.md` with the desired personality prompt
2. Restart the agent process (or hot-reload if supported)

The SOUL.md file can contain arbitrary Markdown with instructions, tone guidelines, persona descriptions, and behavioral rules.

---

## Memory System

### Persistent Memory

Lisa maintains a persistent memory store that survives across sessions and restarts.

- **Storage Location:** `~/.hermes/memory/`
- **Mechanism:** Automatic save/load of conversational context, user preferences, and learned facts
- **Scope:** Cross-session, cross-conversation

### User Profile

A dedicated user profile tracks long-term preferences and metadata:

- **Storage Location:** `~/.hermes/profile/`
- **Contents:** Preferred languages, coding style, communication preferences, name/alias, custom instructions
- **Updates:** Automatically updated as the agent learns user preferences

---

## Speech Processing

### Speech-to-Text (STT)

- **Engine:** OpenAI Whisper (local)
- **Model Size:** `tiny`
- **Deployment:** Runs locally on the host — no external API calls
- **Supported Formats:** ogg, wav, mp3, m4a, flac
- **Language:** Auto-detected with optional language hint

### Text-to-Speech (TTS)

- **Engine:** Microsoft Edge TTS
- **Deployment:** Local execution via `edge-tts` Python package
- **Voice:** Configurable (default varies by locale)
- **Output Format:** ogg (Opus codec for Telegram voice bubbles)

---

## Security

### Secret Redaction

Lisa implements automatic secret redaction across all output channels:

- **Pattern Detection:** Scans all LLM responses and tool outputs for known secret patterns:
  - API keys (NVIDIA, OpenRouter, Telegram, AWS, GitHub, etc.)
  - Bearer tokens and JWTs
  - Private keys (PEM format, SSH keys)
  - Connection strings (database URLs, Redis URIs)
  - Passwords in URLs (`user:pass@host`)
- **Redaction Format:** Secrets are replaced with `[REDACTED:<type>]` (e.g., `[REDACTED:api_key]`)
- **Scope:** Applied to all tool outputs before they are forwarded to the LLM or user

---

## Skills System

Lisa loads custom skills from the skills directory at runtime.

- **Skills Directory:** `~/.hermes/skills/`
- **Loading:** Skills are discovered and loaded at agent startup
- **Structure:** Each skill is a directory containing:
  ```
  ~/.hermes/skills/<skill-name>/
  ├── manifest.json    # Skill metadata and capabilities
  ├── prompt.md        # Skill-specific system prompt additions
  └── tools/           # Optional tool implementations
  ```
- **Activation:** Skills can be activated per-request or persistently
- **Hot Reload:** Skills can be refreshed without full agent restart

---

## Configuration Summary

```yaml
# ~/.hermes/config.yaml (Lisa Kim)

agent:
  name: lisa-kim
  max_turns: 90
  gateway_timeout: 1800

model:
  routing: configurable

toolsets:
  - terminal
  - file
  - search
  - browser
  - process

personality:
  source: ~/.hermes/SOUL.md
  personalities:
    - helpful
    - concise
    - technical
    - creative
    - teacher
    - kawaii
    - catgirl
    - pirate
    - shakespeare

memory:
  enabled: true
  path: ~/.hermes/memory/

profile:
  enabled: true
  path: ~/.hermes/profile/

stt:
  engine: whisper
  model: tiny
  local: true

tts:
  engine: edge
  local: true

security:
  secret_redaction: true

skills:
  path: ~/.hermes/skills/
```
