# Email Integration

## Overview

Two email access methods are available depending on the agent:

- **Lisa** uses the Google Workspace API (see [google-workspace.md](google-workspace.md)) for full Gmail access with OAuth2.
- **Spock** uses **Himalaya**, a terminal-based email client, configured with IMAP/SMTP.

## Himalaya CLI (Spock)

### Version

- Himalaya CLI v1.2.0
- Installed in Spock's Docker container

### Configuration

Configuration file location:

```
~/.config/himalaya/config.toml
```

#### Example Configuration

```toml
[accounts.default]
email = "user@example.com"
display-name = "Spock"

[accounts.default.backend]
type = "imap"
host = "imap.gmail.com"
port = 993
encryption = "tls"

[accounts.default.backend.auth]
type = "passwd"
command = "cat ~/.config/himalaya/.email-password"

[accounts.default.message.send.backend]
type = "smtp"
host = "smtp.gmail.com"
port = 465
encryption = "tls"

[accounts.default.message.send.backend.auth]
type = "passwd"
command = "cat ~/.config/himalaya/.email-password"
```

### Gmail App Password Setup

Gmail requires an **App Password** when 2-Factor Authentication (2FA) is enabled:

1. Enable 2FA on the Google Account (required for app passwords).
2. Go to [Google Account Security](https://myaccount.google.com/security).
3. Under **Signing in to Google**, select **App passwords**.
4. Generate a new app password for "Mail" on your device.
5. Store the 16-character password in the configured password file (e.g., `~/.config/himalaya/.email-password`).

> **Note**: App passwords are being deprecated by Google. If unavailable, the Google Workspace API (used by Lisa) is the recommended alternative.

### Commands

#### List Emails

```bash
himalaya list
```

Lists emails in the current folder (INBOX by default). Shows sender, date, and subject.

#### Read an Email

```bash
himalaya read <email_id>
```

Displays the full content of the specified email.

#### Send an Email

```bash
himalaya send --to "recipient@example.com" --subject "Subject"
```

Opens an editor to compose the body. Alternatively, pipe the body:

```bash
echo "Message body" | himalaya send --to "recipient@example.com" --subject "Subject"
```

### Additional Commands

```bash
# Change folder
himalaya folder <folder_name>

# Search emails
himalaya search <query>

# Delete an email
himalaya delete <email_id>

# Move an email
himalaya move <email_id> <destination_folder>
```

## Lisa — Google Workspace API

Lisa does **not** use Himalaya. Instead, email is handled through the Google Workspace API integration, which provides:

- Full OAuth2 authentication with automatic token refresh
- Gmail search, read, send, and reply
- Access to labels, threads, and attachments
- Rich formatting support

See [google-workspace.md](google-workspace.md) for full documentation.
