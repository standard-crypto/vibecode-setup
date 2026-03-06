FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

ENV DEBIAN_FRONTEND=noninteractive

# ── Apt resilience: retry on transient mirror failures ────────────────────────
# ── Apt resilience ────────────────────────────────────────────────────────────
# Retry on transient network failures.
RUN echo 'Acquire::Retries "5";' > /etc/apt/apt.conf.d/80retries
# Switch Ubuntu sources from HTTP to HTTPS.
# ports.ubuntu.com uses plain HTTP, which is intercepted/cached by transparent
# proxies and Docker Desktop's network layer, causing persistent hash-sum mismatches.
# HTTPS prevents this interception.
RUN sed -i 's|http://ports.ubuntu.com|https://ports.ubuntu.com|g' \
    /etc/apt/sources.list.d/ubuntu.sources

# ── Python 3.12 ──────────────────────────────────────────────────────────────
# Ubuntu 24.04 ships Python 3.12 in main — no PPA needed.
# Use ensurepip instead of python3-pip (pip is in universe, ensurepip is built-in).
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    python3.12 python3.12-venv python3.12-dev \
    && curl -sS https://bootstrap.pypa.io/get-pip.py -o /tmp/get-pip.py \
    && python3.12 /tmp/get-pip.py --break-system-packages \
    && rm /tmp/get-pip.py \
    && ln -sf /usr/bin/python3.12 /usr/local/bin/python \
    && ln -sf /usr/bin/python3.12 /usr/local/bin/python3 \
    && rm -rf /var/lib/apt/lists/*

# ── Node.js 22 + TypeScript ───────────────────────────────────────────────────
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    npm install -g typescript ts-node npm@latest && \
    rm -rf /var/lib/apt/lists/*

# ── Claude Code ───────────────────────────────────────────────────────────────
RUN npm install -g @anthropic-ai/claude-code

# ── Google Cloud CLI ─────────────────────────────────────────────────────────
RUN curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | \
    gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg && \
    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
    > /etc/apt/sources.list.d/google-cloud-sdk.list && \
    apt-get update && apt-get install -y --no-install-recommends google-cloud-cli && \
    rm -rf /var/lib/apt/lists/*

# ── Terraform ─────────────────────────────────────────────────────────────────
RUN curl -fsSL https://apt.releases.hashicorp.com/gpg | \
    gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg && \
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
    > /etc/apt/sources.list.d/hashicorp.list && \
    apt-get update && apt-get install -y --no-install-recommends terraform && \
    rm -rf /var/lib/apt/lists/*

# ── Shell env: auto-load .env if present ─────────────────────────────────────
RUN echo '\n[ -f /workspaces/.env ] && set -a && source /workspaces/.env && set +a' \
    >> /etc/bash.bashrc

WORKDIR /workspaces
