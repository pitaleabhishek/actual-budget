#!/bin/bash
BASE_DIR="/opt/actual-budget"
USERS_DIR="$BASE_DIR/users"

if [ ! -d "$USERS_DIR" ]; then
  echo "No users yet."
  exit 0
fi

for d in "$USERS_DIR"/*/; do
  slug=$(basename "$d")
  container="actual-$slug"
  status=$(docker inspect -f '{{.State.Status}}' "$container" 2>/dev/null || echo "stopped")
  echo "$slug  →  https://${slug}-budget.nirovia.xyz  [$status]"
done
