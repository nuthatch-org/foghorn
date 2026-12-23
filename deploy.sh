#!/usr/bin/env bash
# Deploy Foghorn to the Contabo VPS.
# Usage: ./deploy.sh
#
# Override defaults if needed:
#   VPS=root@100.83.52.109 REMOTE_DIR=/opt/foghorn SSH_KEY=~/.ssh/id_ed25519 ./deploy.sh
#
# Foghorn is self-contained: docker-compose bundles its own Postgres (the `db`
# service + `foghorn_pgdata` volume), so there is no dependency on any external
# database or docker network. Migrations are baked into the binaries via
# sqlx::migrate! and run automatically on startup.
#
# NOTE: config.toml is intentionally excluded from rsync (it holds the gateway
# API key + RPC URL). It must already exist at $REMOTE_DIR/config.toml on the VPS.
set -euo pipefail

VPS="${VPS:-root@100.83.52.109}"
SSH_KEY="${SSH_KEY:-}"
REMOTE_DIR="${REMOTE_DIR:-/opt/foghorn}"

SSH_OPTS=()
if [ -n "$SSH_KEY" ]; then
  SSH_OPTS=(-i "$SSH_KEY")
fi

echo "==> Syncing source to VPS ($VPS:$REMOTE_DIR)..."
# .env is excluded for the same reason as config.toml, and a stronger one: it holds the TAP signer
# key, which spends escrow. It lives only on the box.
rsync -avz --exclude target --exclude .git --exclude node_modules --exclude config.toml --exclude .env \
  -e "ssh ${SSH_OPTS[*]}" \
  "$(dirname "$0")/" "$VPS:$REMOTE_DIR/"

if ! ssh "${SSH_OPTS[@]}" "$VPS" "test -f $REMOTE_DIR/config.toml"; then
  echo "ERROR: $REMOTE_DIR/config.toml missing on VPS. Create it first (see config.example.toml)." >&2
  exit 1
fi

echo "==> Building and starting Foghorn containers..."
ssh "${SSH_OPTS[@]}" "$VPS" \
  "cd $REMOTE_DIR && docker compose build && docker compose up -d"

echo "==> Status:"
ssh "${SSH_OPTS[@]}" "$VPS" \
  "cd $REMOTE_DIR && docker compose ps"

echo ""
echo "Foghorn API is available at http://100.83.52.109:8082/v1/health (Contabo over Tailscale)"
echo "Set FOGHORN_API_URL to your Foghorn endpoint in your Lodestar environment."
