# Getting Started

## Server Requirements

| Requirement | Minimum | Recommended |
|------------|---------|-------------|
| **OS** | Ubuntu 22.04 LTS | Ubuntu 24.04 LTS |
| **RAM** | 4 GB | 8 GB |
| **Storage** | 20 GB | 50 GB SSD |
| **CPU** | 2 cores | 4 cores |
| **Docker** | Engine 24+ | Engine 27+ with Compose v2 |
| **Python** | 3.11 | 3.12 |

## Step 1 — Prepare the Server

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER

# Install Python 3.11+
sudo apt install -y python3.11 python3.11-venv python3-pip

# Install fail2ban
sudo apt install -y fail2ban
```

## Step 2 — Create Telegram Bots

You need **three** separate bots — one per agent.

1. Open Telegram and message **@BotFather**.
2. Send `/newbot`.
3. Name: `Lisa Hermes Agent` → Username: `lisa_hermes_bot` (or your choice).
4. Copy the **bot token** (format: `123456789:ABCdefGHIjklMNOpqrsTUVwxyz`).
5. Repeat for **Spock** and **Isaac**.

Save the three tokens — you'll need them in configuration.

## Step 3 — Get AI Provider Keys

### NVIDIA NIM API Key (Primary — Free)

1. Go to [build.nvidia.com](https://build.nvidia.com).
2. Sign in with email or GitHub.
3. Navigate to **API Keys** → **Generate Key**.
4. Copy the key (prefix: `nvapi-...`).

**Free tier:** Rate-limited but sufficient for personal multi-agent use.

### OpenRouter API Key (Fallback)

1. Go to [openrouter.ai](https://openrouter.ai).
2. Sign up and go to **Keys** → **Create Key**.
3. Copy the key (prefix: `sk-or-...`).

**Free tier:** Some models available at zero cost; useful as a fallback when NVIDIA NIM rate-limits.

## Step 4 — Install Hermes Agent (for Lisa)

```bash
# Create a dedicated user
sudo useradd -m -s /bin/bash hermes

# Install Hermes Agent
sudo -u hermes pip3 install --user hermes-agent

# Verify installation
sudo -u hermes /home/hermes/.local/bin/hermes-agent --version
```

## Step 5 — Clone and Configure This Repo

```bash
# Clone
cd /opt
sudo git clone https://github.com/your-org/hermes-agents.git
cd hermes-agents

# Set ownership
sudo chown -R hermes:hermes /opt/hermes-agents
```

### Configure Lisa

```bash
# Copy the example config
cp configs/lisa/config.yaml.example configs/lisa/config.yaml
```

Edit `configs/lisa/config.yaml`:

```yaml
agent:
  name: "Lisa"
  telegram_bot_token: "${LISA_BOT_TOKEN}"  # Set via env var

ai:
  provider: "nvidia"
  model: "meta/llama-3.1-405b-instruct"
  base_url: "https://integrate.api.nvidia.com/v1"
  api_key: "${NVIDIA_API_KEY}"
  fallback_provider: "openrouter"
  fallback_api_key: "${OPENROUTER_API_KEY}"
  max_turns: 45
  retries: 3
  retry_backoff_seconds: 2

memory:
  path: "/home/hermes/.hermes/lisa"
  format: "jsonl"

tools:
  - google_workspace
  - email
  - browser
  - filesystem
```

### Configure Spock

Edit `configs/spock/config.yaml`:

```yaml
agent:
  name: "Spock"
  telegram_bot_token: "${SPOCK_BOT_TOKEN}"

ai:
  provider: "nvidia"
  model: "meta/llama-3.1-405b-instruct"
  base_url: "https://integrate.api.nvidia.com/v1"
  api_key: "${NVIDIA_API_KEY}"
  fallback_provider: "openrouter"
  fallback_api_key: "${OPENROUTER_API_KEY}"
  max_turns: 45
  retries: 3
  retry_backoff_seconds: 2

memory:
  path: "/home/hermes/.hermes/spock"
  format: "jsonl"

tools:
  - crypto
  - web_search
  - data_analysis
```

### Configure Isaac

Edit `configs/isaac/config.yaml`:

```yaml
agent:
  name: "Isaac"
  telegram_bot_token: "${ISAAC_BOT_TOKEN}"

ai:
  provider: "nvidia"
  model: "meta/llama-3.1-405b-instruct"
  base_url: "https://integrate.api.nvidia.com/v1"
  api_key: "${NVIDIA_API_KEY}"
  fallback_provider: "openrouter"
  fallback_api_key: "${OPENROUTER_API_KEY}"
  max_turns: 45
  retries: 3
  retry_backoff_seconds: 2

memory:
  path: "/home/hermes/.hermes/isaac"
  format: "jsonl"

tools:
  - code_execution
  - web_search
  - pwa_builder
  - remote_desktop
```

## Step 6 — Create the systemd Service for Lisa

```bash
sudo tee /etc/systemd/system/hermes-lisa.service << 'EOF'
[Unit]
Description=Hermes Agent - Lisa
After=network-online.target docker.service
Wants=network-online.target

[Service]
Type=simple
User=hermes
WorkingDirectory=/home/hermes
ExecStart=/home/hermes/.local/bin/hermes-agent --config /opt/hermes-agents/configs/lisa/config.yaml
Restart=on-failure
RestartSec=10
EnvironmentFile=/opt/hermes-agents/.env

[Install]
WantedBy=multi-user.target
EOF
```

Create the environment file:

```bash
sudo tee /opt/hermes-agents/.env << 'EOF'
NVIDIA_API_KEY=nvapi-your-key-here
OPENROUTER_API_KEY=sk-or-your-key-here
LISA_BOT_TOKEN=123456:ABC-lisa-token
SPOCK_BOT_TOKEN=123456:ABC-spock-token
ISAAC_BOT_TOKEN=123456:ABC-isaac-token
EOF

sudo chmod 600 /opt/hermes-agents/.env
sudo chown hermes:hermes /opt/hermes-agents/.env
```

## Step 7 — Build Docker Images for Spock and Isaac

```bash
cd /opt/hermes-agents

# Build both images
docker build -t hermes-spock -f docker/Dockerfile.spock .
docker build -t hermes-isaac -f docker/Dockerfile.isaac .
```

### Example Dockerfile (Spock)

```dockerfile
FROM python:3.12-slim

RUN pip install --no-cache-dir hermes-agent

COPY configs/spock/config.yaml /etc/hermes/config.yaml

RUN useradd -m hermes
USER hermes
WORKDIR /home/hermes

ENTRYPOINT ["hermes-agent", "--config", "/etc/hermes/config.yaml"]
```

## Step 8 — Run Docker Containers

### Option A: docker compose

```bash
cd /opt/hermes-agents
docker compose -f docker/docker-compose.yaml up -d
```

### Option B: Manual docker run

```bash
# Create persistent volumes
docker volume create spock-memory
docker volume create isaac-memory

# Spock
docker run -d \
  --name hermes-spock \
  --memory=1g \
  --restart unless-stopped \
  --env-file /opt/hermes-agents/.env \
  -e TELEGRAM_BOT_TOKEN=${SPOCK_BOT_TOKEN} \
  -v spock-memory:/home/hermes/.hermes \
  hermes-spock

# Isaac
docker run -d \
  --name hermes-isaac \
  --memory=1g \
  --restart unless-stopped \
  --env-file /opt/hermes-agents/.env \
  -e TELEGRAM_BOT_TOKEN=${ISAAC_BOT_TOKEN} \
  -v isaac-memory:/home/hermes/.hermes \
  hermes-isaac
```

## Step 9 — Configure fail2ban

```bash
sudo tee /etc/fail2ban/jail.local << 'EOF'
[sshd]
enabled  = true
port     = ssh
filter   = sshd
logpath  = /var/log/auth.log
maxretry = 3
findtime = 600
bantime  = 3600
EOF

sudo systemctl enable fail2ban
sudo systemctl restart fail2ban

# Check status
sudo fail2ban-client status sshd
```

## Step 10 — Configure iptables

```bash
# Install iptables-persistent
sudo apt install -y iptables-persistent

# Lock Supabase ports to localhost
sudo iptables -I DOCKER-USER -i lo -p tcp --dport 5432 -j ACCEPT
sudo iptables -I DOCKER-USER -i lo -p tcp --dport 8000 -j ACCEPT
sudo iptables -I DOCKER-USER -i lo -p tcp --dport 3000 -j ACCEPT
sudo iptables -A DOCKER-USER -p tcp --dport 5432 -j DROP
sudo iptables -A DOCKER-USER -p tcp --dport 8000 -j DROP
sudo iptables -A DOCKER-USER -p tcp --dport 3000 -j DROP

# Persist
sudo netfilter-persistent save
```

## Step 11 — Start Lisa

```bash
sudo systemctl daemon-reload
sudo systemctl enable hermes-lisa
sudo systemctl start hermes-lisa

# Check logs
sudo journalctl -u hermes-lisa -f
```

## Step 12 — Test All Agents

Open Telegram and send a test message to each bot:

1. **@lisa\_hermes\_bot** → "Hello Lisa, what can you do?"
2. **@spock\_hermes\_bot** → "Hello Spock, analyze BTC price trend."
3. **@isaac\_hermes\_bot** → "Hello Isaac, create a simple PWA todo app."

Verify each agent responds. Check logs if any agent fails:

```bash
# Lisa logs
sudo journalctl -u hermes-lisa --no-pager -n 50

# Spock logs
docker logs hermes-spock --tail 50

# Isaac logs
docker logs hermes-isaac --tail 50
```

## Troubleshooting

| Issue | Check |
|-------|-------|
| Bot doesn't respond | Verify bot token in `.env` and container environment |
| 429 Too Many Requests | Reduce `max_turns` or add retry delay — see [AI Providers](ai-providers.md) |
| Container OOM killed | Increase `--memory` limit or reduce model context |
| Supabase connection refused | Verify iptables rules allow localhost access |
| SSH brute force alerts | Check `fail2ban-client status sshd` |
