# Security

## Overview

The Hermes agent infrastructure implements multiple layers of security: network-level firewall rules, authentication enforcement, brute-force protection, secret management, and database-level access control.

---

## fail2ban

### Configuration

fail2ban protects SSH from brute-force attacks.

**Jail configuration** (`/etc/fail2ban/jail.local` or equivalent):

```ini
[sshd]
enabled  = true
port     = ssh
filter   = sshd
logpath  = /var/log/auth.log
maxretry = 3
findtime = 10m
bantime  = 24h
```

### Parameters

- **`maxretry = 3`**: An IP is banned after 3 failed authentication attempts.
- **`findtime = 10m`**: Failed attempts are counted within a 10-minute window.
- **`bantime = 24h`**: Banned IPs are blocked for 24 hours.

### Monitoring

```bash
# Check fail2ban status
sudo fail2ban-client status sshd

# View banned IPs
sudo fail2ban-client status sshd

# Unban an IP
sudo fail2ban-client set sshd unbanip <ip_address>
```

---

## iptables Firewall Rules

### DOCKER-USER Chain

Docker's `DOCKER-USER` chain is used for custom firewall rules that apply to Docker network traffic. These rules are evaluated before Docker's default routing rules.

### Blocked Ports (External Access Denied)

The following ports are **blocked** for external access:

| Port | Service | Reason |
|------|---------|--------|
| 5432 | PostgreSQL (Supabase DB) | Direct database access — internal only |
| 6543 | Supavisor (Connection Pooler) | Database pooler — internal only |
| 8000 | Kong (Supabase API HTTP) | REST API — internal only |
| 8443 | Kong (Supabase API HTTPS) | REST API — internal only |
| 3333 | Supabase Studio | Admin dashboard — internal only |
| 6080 | noVNC | Remote desktop — SSH tunnel only |
| 8787 | Lisa Web | Internal agent interface — not exposed |

### Allowed Ports (External Access Permitted)

| Port | Service | Reason |
|------|---------|--------|
| 3050 | Workspace Manager | PWA dashboard — publicly accessible |
| 8081 | Lisa Omnipresent | PWA image generation — publicly accessible |

### Allowed Traffic

The following traffic is explicitly permitted:

- **Docker internal networks**: All inter-container communication is allowed.
- **Localhost (127.0.0.1)**: All localhost traffic is allowed for service-to-service communication.

### iptables Rule Summary

```bash
# Block Supabase ports
iptables -I DOCKER-USER -p tcp --dport 5432 -j DROP
iptables -I DOCKER-USER -p tcp --dport 6543 -j DROP
iptables -I DOCKER-USER -p tcp --dport 8000 -j DROP
iptables -I DOCKER-USER -p tcp --dport 8443 -j DROP
iptables -I DOCKER-USER -p tcp --dport 3333 -j DROP

# Block noVNC
iptables -I DOCKER-USER -p tcp --dport 6080 -j DROP

# Block Lisa web interface
iptables -I DOCKER-USER -p tcp --dport 8787 -j DROP

# Allow Docker internal networks
iptables -I DOCKER-USER -s 172.16.0.0/12 -j RETURN
iptables -I DOCKER-USER -s 192.168.0.0/16 -j RETURN

# Allow localhost
iptables -I DOCKER-USER -s 127.0.0.1 -j RETURN

# Default: allow established connections
iptables -I DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
```

> **Note**: Rules are order-dependent. More specific rules (DROP) should be evaluated before general RETURN rules. Adjust rule order accordingly.

---

## Secret Redaction

### Configuration

Hermes agents support automatic secret redaction in outputs:

```yaml
security:
  redact_secrets: true
```

When enabled, the agent automatically detects and redacts sensitive values in its responses, including:

- API keys and tokens
- Passwords and credentials
- OAuth tokens and secrets
- Database connection strings

### Redaction Behavior

- Sensitive patterns are matched using regular expressions.
- Matched values are replaced with `[REDACTED]` in the output.
- Redaction applies to both agent responses and logged output.

---

## API Key Storage

API keys and other secrets are stored securely:

- **Environment variables**: Primary storage for runtime secrets (e.g., `TELEGRAM_BOT_TOKEN`, Supabase keys).
- **`.env` files**: Used by Docker-based agents. File permissions should be restricted (`chmod 600 .env`).
- **Configuration files**: OAuth credentials (e.g., `google_client_secret.json`) are stored in `~/.hermes/` with restricted permissions.
- **Token files**: OAuth refresh tokens (e.g., `google_token.json`) are stored alongside credentials.

### Best Practices

- Never commit `.env` files or credential files to version control.
- Rotate API keys and tokens periodically.
- Use minimal-privilege OAuth scopes.
- Audit file permissions on all credential files regularly.

---

## Row-Level Security (RLS)

All Supabase tables have Row-Level Security enabled to enforce per-user data isolation.

### Tables with RLS

| Table | RLS Status | Policy |
|-------|------------|--------|
| `todos` | ✅ Enabled | Users can only access their own tasks (`auth.uid() = user_id`) |
| `generations` | ✅ Enabled | Users can only access their own generations (`auth.uid() = user_id`) |
| `quick_links` | ✅ Enabled | Users can only access their own links (`auth.uid() = user_id`) |

### How RLS Works

1. A user authenticates via Supabase Auth and receives a JWT.
2. The JWT is included in all API requests to PostgREST.
3. PostgREST extracts the `auth.uid()` from the JWT.
4. RLS policies evaluate `auth.uid()` against the `user_id` column.
5. Only rows matching the authenticated user's ID are returned or modified.

This ensures that even if the REST API is accessible, users cannot read or modify another user's data.

See [supabase.md](supabase.md) for the full RLS policy definitions.

---

## Security Checklist

- [x] SSH protected by fail2ban (3 retries / 10min / 24h ban)
- [x] Supabase ports blocked externally via iptables
- [x] noVNC port blocked (SSH tunnel required)
- [x] Agent web interface (8787) blocked externally
- [x] PWA applications (3050, 8081) selectively allowed
- [x] Docker internal networks permitted for inter-container communication
- [x] Localhost traffic permitted for service-to-service communication
- [x] Secret redaction enabled in agent configuration
- [x] RLS enabled on all Supabase tables
- [x] Email/password authentication required for Supabase access
- [x] Telegram chat authorization enforced (TELEGRAM_ALLOWED_CHATS)
- [x] OAuth2 credentials stored with restricted file permissions
