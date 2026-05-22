FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV HERMES_HOME=/root/.hermes

# Minimal dependencies — chat agent + WhatsApp bridge
RUN apt-get update && apt-get install -y \
    curl git python3 python3-venv python3-pip bash \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 20 for WhatsApp bridge (Baileys)
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Install Hermes Agent
RUN curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash

# Install WhatsApp bridge dependencies
RUN cd /usr/local/lib/hermes-agent/scripts/whatsapp-bridge && npm install

# Copy personality and config
COPY SOUL.md /root/.hermes/SOUL.md
COPY config.yaml /root/.hermes/config.yaml

CMD ["hermes", "gateway", "run"]
