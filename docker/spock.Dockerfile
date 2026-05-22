FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV HERMES_HOME=/root/.hermes

# Core dependencies
RUN apt-get update && apt-get install -y \
    curl git python3 python3-venv python3-pip bash sudo \
    nodejs npm build-essential libssl-dev pkg-config \
    && rm -rf /var/lib/apt/lists/*

# Install Hermes Agent
RUN curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash

# Install Foundry (Solidity compiler + deployment toolkit)
RUN curl -L https://foundry.paradigm.xyz | bash && \
    /root/.foundry/bin/foundryup && \
    ln -s /root/.foundry/bin/* /usr/local/bin/ || true

# Install crypto JS libraries globally
RUN npm install -g \
    ethers@6 \
    @solana/web3.js \
    @solana/spl-token

# Install GitHub CLI
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list > /dev/null && \
    apt-get update && apt-get install -y gh && rm -rf /var/lib/apt/lists/*

# Install Himalaya (email CLI)
RUN curl -L https://github.com/pimalaya/himalaya/releases/download/v1.2.0/himalaya.x86_64-linux.tgz | tar xz -C /usr/local/bin

# Install Codex CLI
RUN npm install -g @openai/codex

# Create workspace
RUN mkdir -p /workspace

# Copy personality and config
COPY SOUL.md /root/.hermes/SOUL.md
COPY config.yaml /root/.hermes/config.yaml

WORKDIR /workspace

CMD ["hermes", "gateway", "run"]
