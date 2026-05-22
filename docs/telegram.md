# Telegram Bot Integration

## Overview

All Hermes agents communicate with users through Telegram bots. Each agent runs as a separate bot with its own token. Messages are received via a gateway polling mechanism and forwarded to the agent for processing.

## Bot Creation

Bots are created through Telegram's official bot creation flow:

1. Open Telegram and search for **@BotFather**.
2. Send the command `/newbot`.
3. Provide a display name for the bot (e.g., "Lisa Agent").
4. Provide a username (must end in `bot`, e.g., `lisa_hermes_bot`).
5. BotFather returns the **bot token** (format: `123456789:ABCdefGHIjklMNOpqrsTUVwxyz`).
6. Save the token securely — it is required for all API interactions.

### Additional BotFather Configuration

```bash
/setdescription    — Bot description shown in profiles
/setabouttext      — About text for the bot
/setuserpic        — Bot profile picture
/setcommands       — Register bot commands for autocomplete
```

## Configuration

### Lisa (Native Agent)

Lisa uses environment variables for Telegram configuration:

```bash
TELEGRAM_ALLOWED_CHATS=123456789,987654321
TELEGRAM_REACTIONS=true
```

- **`TELEGRAM_ALLOWED_CHATS`**: Comma-separated list of Telegram chat/user IDs that are authorized to interact with Lisa. Messages from unauthorized chats are ignored.
- **`TELEGRAM_REACTIONS`**: When set to `true`, Lisa can add emoji reactions to messages.

### Docker Agents (Spock, Isaac, etc.)

Docker-based agents use an `.env` file for configuration:

```env
TELEGRAM_BOT_TOKEN=123456789:ABCdefGHIjklMNOpqrsTUVwxyz
GATEWAY_ALLOW_ALL_USERS=false
```

- **`TELEGRAM_BOT_TOKEN`**: The bot token obtained from BotFather.
- **`GATEWAY_ALLOW_ALL_USERS`**: When `true`, the gateway accepts messages from any user. When `false`, only allowed user IDs are accepted (configured separately).

> **Important**: Each agent must have its own unique bot token. Sharing tokens between agents is not supported.

## Message Flow

```
User
  │
  ▼
Telegram API (cloud)
  │
  ▼
Hermes Gateway (long polling)
  │
  ▼
Agent (Lisa / Spock / Isaac)
  │
  ▼
Response
  │
  ▼
Hermes Gateway
  │
  ▼
Telegram API (sendMessage)
  │
  ▼
User
```

1. The **user** sends a message to the bot's Telegram chat.
2. The **Telegram API** holds the message on Telegram's servers.
3. The **Hermes gateway** polls the Telegram API using `getUpdates` (long polling).
4. The gateway forwards the message to the **agent** for processing.
5. The **agent** processes the message and generates a response.
6. The response is sent back through the **gateway** to the **Telegram API** via `sendMessage`.
7. The **user** receives the response in their Telegram chat.

## Features

### Voice Messages (Speech-to-Text)

Voice messages sent to the bot are automatically transcribed using Speech-to-Text (STT). The audio file is downloaded from Telegram, processed, and the transcribed text is passed to the agent as a regular text message.

### Typing Indicators

The gateway sends "typing" chat actions (`sendChatAction` with `typing`) while the agent is processing a request, providing visual feedback to the user.

### Reactions

When enabled (`TELEGRAM_REACTIONS=true`), the agent can add emoji reactions to user messages using `setMessageReaction`. This provides lightweight acknowledgment without sending a full text response.

### Markdown Support

Bot responses support Telegram's Markdown formatting:

- **Bold**: `**text**`
- *Italic*: `*text*`
- ~~Strikethrough~~: `~~text~~`
- `Inline code`: `` `code` ``
- Code blocks: ` ```code``` `
- [Links](url): `[text](url)`

## Bot Commands

These commands are registered with Telegram for autocomplete:

### `/new`

Resets the conversation context. Starts a fresh session with the agent, clearing any prior conversation history.

### `/stop`

Stops the current agent process or cancels an ongoing operation.

## Troubleshooting

- **Bot not responding**: Verify the bot token is correct and the gateway is running.
- **Messages from unauthorized users ignored**: Check `TELEGRAM_ALLOWED_CHATS` or `GATEWAY_ALLOW_ALL_USERS` settings.
- **Webhook vs. polling conflict**: Hermes uses long polling. If a webhook was previously set, remove it via the Telegram API: `https://api.telegram.org/bot<TOKEN>/deleteWebhook`.
- **Rate limiting**: Telegram enforces rate limits (~30 messages/second). The gateway handles throttling automatically.
