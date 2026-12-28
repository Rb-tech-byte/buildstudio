#!/usr/bin/env bash
set -euo pipefail

SERVER_HOST="${SERVER_HOST:-37.60.224.71}"
SERVER_USER="${SERVER_USER:-root}"
SERVER_PATH="${SERVER_PATH:-/home/studiobuilder.ak23studiokits.com/public_html}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519_ak23}"
SERVER_PORT="${SERVER_PORT:-22}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "==> 1. Building frontend locally..."
if [ ! -d node_modules ]; then
  npm ci --legacy-peer-deps
fi
VITE_API_BASE_URL="https://studiobuilder.ak23studiokits.com/backend/api" npm run build

echo "==> 2. Staging clean deploy bundle..."
STAGE_DIR="$ROOT_DIR/.deploy_tmp"
rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR/backend"

cp -r dist/. "$STAGE_DIR/"
cp -r backend/api "$STAGE_DIR/backend/"
cp -r backend/admin "$STAGE_DIR/backend/"
cp backend/config.php "$STAGE_DIR/backend/"

echo "==> 3. Syncing to $SERVER_USER@$SERVER_HOST:$SERVER_PATH..."
rsync -az --delete \
  --exclude='backend/config.local.php' \
  --exclude='backend/uploads/' \
  --exclude='.well-known/' \
  -e "ssh -i $SSH_KEY -p $SERVER_PORT" \
  "$STAGE_DIR/" "${SERVER_USER}@${SERVER_HOST}:${SERVER_PATH}/"

ssh -i "$SSH_KEY" -p "$SERVER_PORT" "${SERVER_USER}@${SERVER_HOST}" "
  mkdir -p '${SERVER_PATH}/backend/uploads'
  chown -R studi6862:studi6862 '${SERVER_PATH}'
  chmod -R 755 '${SERVER_PATH}/backend/uploads'
"

rm -rf "$STAGE_DIR"
echo "==> Done! Live site updated at https://studiobuilder.ak23studiokits.com"

