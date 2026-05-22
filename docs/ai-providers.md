# AI Providers

## NVIDIA NIM (Primary)

NVIDIA NIM provides **free** inference access to top-tier open-source models through an OpenAI-compatible API.

### Setup

| Field | Value |
|-------|-------|
| **Base URL** | `https://integrate.api.nvidia.com/v1` |
| **Auth** | Bearer token in `Authorization` header |
| **Key Format** | `nvapi-...` |
| **Get Key** | [build.nvidia.com](https://build.nvidia.com) → Sign in → API Keys → Generate |

### Available Models

| Model | Context | Notes |
|-------|---------|-------|
| `meta/llama-3.1-405b-instruct` | 128K | Best quality, slower |
| `meta/llama-3.1-70b-instruct` | 128K | Good balance |
| `meta/llama-3.1-8b-instruct` | 128K | Fastest, lighter reasoning |
| `mistralai/mixtral-8x22b-instruct` | 64K | Strong multilingual |
| `google/gemma-2-27b-it` | 8K | Compact and fast |

### Rate Limits (Free Tier)

- **Requests per minute:** ~40 (varies by model)
- **Tokens per minute:** ~8,000
- **Concurrency:** 1–2 simultaneous requests

Rate limits reset on a rolling window. If you hit 429s consistently, consider:
- Using a smaller model for routine tasks.
- Increasing `retry_backoff_seconds` in your config.
- Setting `max_turns` lower to reduce context size per request.

### Key Storage

Store your NVIDIA API key securely:

```bash
# In .env file (chmod 600)
NVIDIA_API_KEY=nvapi-your-key-here

# Or as a Docker secret
echo "nvapi-your-key-here" | docker secret create nvidia_api_key -
```

**Never commit API keys to git.** Use `.env` files (added to `.gitignore`) or environment variables.

---

## OpenRouter (Fallback)

OpenRouter aggregates multiple AI providers behind a single API. Useful as a fallback when NVIDIA NIM is unavailable or rate-limited.

### Setup

| Field | Value |
|-------|-------|
| **Base URL** | `https://openrouter.ai/api/v1` |
| **Auth** | Bearer token in `Authorization` header |
| **Key Format** | `sk-or-...` |
| **Get Key** | [openrouter.ai](https://openrouter.ai) → Sign up → Keys → Create |

### Free Tier Models

OpenRouter offers several models at zero cost (subject to change):

| Model | Context | Cost |
|-------|---------|------|
| `meta-llama/llama-3.1-8b-instruct:free` | 128K | Free |
| `google/gemma-2-9b-it:free` | 8K | Free |
| `mistralai/mistral-7b-instruct:free` | 32K | Free |

Paid models are also available if you add credits.

### Fallback Pattern

When NVIDIA NIM fails (rate limit, timeout, 5xx error), the agent automatically falls back to OpenRouter:

```
NVIDIA NIM ──► Error? ──► OpenRouter ──► Response
     │                        │
     └── Success ─────────────┴── Return to user
```

The fallback is transparent to the user — the agent handles it internally.

---

## Provider Routing Configuration

### Retry Strategy

The agent uses a **3-retry with exponential backoff** strategy:

| Retry | Delay | Trigger |
|-------|-------|---------|
| 1st | 2s | 429, 500, 502, 503, 504 |
| 2nd | 4s | Same errors |
| 3rd | 8s | Same errors |
| After 3rd | — | Fall back to secondary provider |

### Config YAML Pattern

```yaml
ai:
  # Primary provider
  provider: "nvidia"
  model: "meta/llama-3.1-405b-instruct"
  base_url: "https://integrate.api.nvidia.com/v1"
  api_key: "${NVIDIA_API_KEY}"

  # Retry configuration
  retries: 3
  retry_backoff_seconds: 2      # 2s → 4s → 8s
  retry_on_status_codes:         # Which HTTP codes trigger retry
    - 429
    - 500
    - 502
    - 503
    - 504

  # Fallback provider
  fallback_provider: "openrouter"
  fallback_model: "meta-llama/llama-3.1-8b-instruct:free"
  fallback_base_url: "https://openrouter.ai/api/v1"
  fallback_api_key: "${OPENROUTER_API_KEY}"

  # Session management
  max_turns: 45                  # Max messages before session reset
  temperature: 0.7
```

### Per-Agent Model Selection

You can configure different models per agent:

```yaml
# Lisa — highest quality
ai:
  model: "meta/llama-3.1-405b-instruct"

# Spock — balanced for analysis
ai:
  model: "meta/llama-3.1-70b-instruct"

# Isaac — fastest for code generation
ai:
  model: "meta/llama-3.1-8b-instruct"
```

---

## Session Bloat Warning

### The Problem

When a conversation exceeds **~200 messages** in a single session, the accumulated context becomes very large. Each API request sends the full conversation history, which:

1. **Hits token rate limits** — large payloads consume your per-minute token budget.
2. **Triggers 429 errors** — NVIDIA NIM rate-limits based on tokens, not just requests.
3. **Degrades response quality** — models lose coherence with extremely long contexts.

### The Solution

Set `max_turns` to approximately **45** in each agent's config:

```yaml
ai:
  max_turns: 45
```

This limits each session to ~45 user-assistant exchange pairs (~90 messages total). When the limit is reached, the agent:

1. Summarizes the conversation so far.
2. Starts a new session with the summary as context.
3. Continues seamlessly from the user's perspective.

### Monitoring Session Size

Check session file sizes to detect bloat:

```bash
# Lisa
du -sh ~/.hermes/lisa/sessions/
wc -l ~/.hermes/lisa/sessions/*.jsonl

# Spock
docker exec hermes-spock du -sh /home/hermes/.hermes/sessions/

# Isaac
docker exec hermes-isaac du -sh /home/hermes/.hermes/sessions/
```

If any JSONL file exceeds **2 MB**, consider lowering `max_turns` or manually pruning old sessions.

### Rate Limit Recovery

If you're already rate-limited:

```bash
# Wait for the rolling window to reset (typically 60 seconds)
# Then reduce max_turns before restarting

# Restart Lisa
sudo systemctl restart hermes-lisa

# Restart Docker agents
docker restart hermes-spock hermes-isaac
```
