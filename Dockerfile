# Extension layer on top of the official pre-built OpenClaw image.
# The official image handles the full multi-stage source build, compiled
# gateway, Playwright support, and all OpenClaw internals. This Dockerfile
# only adds site-specific tools and remaps the UID for TrueNAS Scale.
#
# Build workflow:
#   docker pull ghcr.io/openclaw/openclaw:latest
#   docker build -t openclaw:truenas .
#
# To target a pinned release instead of latest:
#   docker build --build-arg OPENCLAW_BASE=ghcr.io/openclaw/openclaw:2026.2.26 -t openclaw:truenas .
# https://github.com/openclaw/openclaw/pkgs/container/openclaw
ARG OPENCLAW_BASE=ghcr.io/openclaw/openclaw:2026.3.13-1
FROM ${OPENCLAW_BASE}

# UID/GID for the container's `node` user.
# 568 is the TrueNAS Scale default app user — match this to the owner of
# your TrueNAS datasets so bind-mounted volumes are writable without chown.
ARG PUID=568
ARG PGID=568

# All installation steps run as root; USER node is restored at the end.
USER root

ENV DEBIAN_FRONTEND=noninteractive \
    # Allow pip to install packages system-wide in the container.
    # The venv requirement is intended for host systems, not containers.
    PIP_BREAK_SYSTEM_PACKAGES=1

# Add the GitHub CLI apt repository, then install all extra system packages
# in one layer to avoid leaving the apt cache in an intermediate layer.
# Chromium/Playwright system deps are already handled by the base image.
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        | tee /etc/apt/sources.list.d/github-cli.list \
    && apt-get update && apt-get install -y --no-install-recommends \
        ffmpeg \
        gh \
        jq \
        python3 \
        python3-pip \
        python3-venv \
        python3-dev \
        build-essential \
    && rm -rf /var/lib/apt/lists/*

# Install npm-based CLI tools globally.
# These land in /usr/local/lib/node_modules (root-owned, world-readable),
# so the non-root node user can execute them without ownership changes.
# TODO: Pin to specific versions for reproducible builds, e.g.:
#   @anthropic-ai/claude-code@1.x.x @google/gemini-cli@x.x.x
RUN npm install -g \
    @anthropic-ai/claude-code \
    @google/gemini-cli

# Remap the built-in `node` user/group from UID/GID 1000 to the target
# UID/GID. Only /home/node needs chown — /app files are world-readable so
# the process can read them without owning them, and it never writes there.
RUN groupmod -g ${PGID} node \
    && usermod -u ${PUID} node \
    && chown -R ${PUID}:${PGID} /home/node

USER node
