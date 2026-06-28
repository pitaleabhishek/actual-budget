#!/bin/bash
set -e

SLUG="$1"
BASE_DIR="/opt/actual-budget"
USERS_DIR="$BASE_DIR/users"

if [ -z "$SLUG" ]; then
  echo "Usage: $0 <name-slug>" >&2
  echo "Users:" && ls "$USERS_DIR" 2>/dev/null
  exit 1
fi

USER_DIR="$USERS_DIR/$SLUG"

if [ ! -d "$USER_DIR" ]; then
  echo "User not found: $SLUG" >&2
  exit 1
fi

CONTAINER="actual-$SLUG"
HOSTNAME="${SLUG}-budget.nirovia.xyz"

docker compose -f "$USER_DIR/docker-compose.yml" -p "actual-$SLUG" down 2>/dev/null || true
sudo rm -rf "$USER_DIR"

docker exec actual-caddy curl -s -X DELETE "http://localhost:2019/id/$HOSTNAME" > /dev/null 2>&1 || true

echo "Removed $SLUG ($HOSTNAME)"
