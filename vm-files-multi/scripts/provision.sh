#!/bin/sh
# Actual Budget user provisioner — name-based URLs, outputs PROGRESS for real-time UI

NAME="$1"
EMAIL="${2:-unknown@internal}"
BASE_DIR="/opt/actual-budget"
USERS_DIR="$BASE_DIR/users"
TEMPLATE="$BASE_DIR/templates/docker-compose.yml"
NETWORK="actual-net"
MEM_LIMIT="64m"
CF_API_TOKEN="CHANGEME-your-cloudflare-api-token"
CF_ACCOUNT="65a3ecd6507ca926ce1f3d974cf78bb8"
CF_TUNNEL="6c3b05c9-cb27-4b1f-a9d2-f0fefac39cc5"

if [ -z "$NAME" ] || [ -z "$EMAIL" ]; then
  echo '{"error":"Name and email required"}'
  exit 1
fi

SLUG=$(echo "$NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g; s/--*/-/g; s/^-//; s/-$//')
CONTAINER="actual-$SLUG"
USER_DIR="$USERS_DIR/$SLUG"
HOSTNAME="${SLUG}-budget.nirovia.xyz"
SUB_URL="https://${HOSTNAME}"

# Check for duplicate slug
if [ -d "$USER_DIR" ]; then
  if docker ps -a --filter "name=$CONTAINER" --format '{{.Names}}' 2>/dev/null | grep -q "$CONTAINER"; then
    echo "PROGRESS: Instance already exists"
  else
    echo "PROGRESS: Recreating container..."
    mkdir -p "$USER_DIR/data"
    sed "s/__CONTAINER__/$CONTAINER/g; s|__DATA_DIR__|$USER_DIR/data|g; s/__MEM_LIMIT__/$MEM_LIMIT/g; s/__NETWORK__/$NETWORK/g" \
      "$TEMPLATE" > "$USER_DIR/docker-compose.yml"
docker compose -f "$USER_DIR/docker-compose.yml" -p "actual-$SLUG" up -d > /dev/null 2>&1

# Wait for the database to be created, then add the SimpleFIN cache-busting trigger
for i in 1 2 3 4 5; do
  if [ -f "$USER_DIR/data/server-files/account.sqlite" ]; then
    sqlite3 "$USER_DIR/data/server-files/account.sqlite" \
      "CREATE TRIGGER IF NOT EXISTS clear_simplefin_accesskey_on_token_change
       AFTER INSERT ON secrets
       WHEN NEW.name = 'simplefin_token'
       BEGIN
         DELETE FROM secrets WHERE name = 'simplefin_accessKey';
       END;" 2>/dev/null || true
    break
  fi
  sleep 1
done
  fi
  docker exec actual-caddy curl -s -X POST http://localhost:2019/config/apps/http/servers/srv0/routes \
    -H 'Content-Type: application/json' \
    -d "{\"match\":[{\"host\":[\"$HOSTNAME\"]}],\"handle\":[{\"handler\":\"reverse_proxy\",\"upstreams\":[{\"dial\":\"$CONTAINER:5006\"}]}]}" \
    > /dev/null 2>&1 || true
  echo "{\"url\":\"$SUB_URL\"}"
  exit 0
fi
if docker ps -a --filter "name=actual-$SLUG" --format '{{.Names}}' 2>/dev/null | grep -q "actual-$SLUG"; then
  echo '{"error":"name_taken"}'
  exit 0
fi

echo "PROGRESS: Creating container..."

mkdir -p "$USER_DIR/data"

sed "s/__CONTAINER__/$CONTAINER/g; s|__DATA_DIR__|$USER_DIR/data|g; s/__MEM_LIMIT__/$MEM_LIMIT/g; s/__NETWORK__/$NETWORK/g" \
  "$TEMPLATE" > "$USER_DIR/docker-compose.yml"

docker compose -f "$USER_DIR/docker-compose.yml" -p "actual-$SLUG" up -d > /dev/null 2>&1

echo "PROGRESS: Setting up DNS..."

/usr/local/bin/cloudflared tunnel route dns "$CF_TUNNEL" "$HOSTNAME" > /dev/null 2>&1 || true

echo "PROGRESS: Configuring Cloudflare routing..."
sleep 3

CURRENT_INGRESS=$(curl -sf "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT/cfd_tunnel/$CF_TUNNEL/configurations" \
  -H "Authorization: Bearer $CF_API_TOKEN" | \
  python3 -c "import sys,json; d=json.load(sys.stdin); print(json.dumps(d['result']['config']['ingress']))" 2>/dev/null || echo '[]')

NEW_INGRESS=$(echo "$CURRENT_INGRESS" | python3 -c "
import sys, json
ingress = json.loads(sys.stdin.read())
catch_all = next((r for r in ingress if 'hostname' not in r), None)
filtered = [r for r in ingress if 'hostname' in r]
new_rule = {'hostname': '$HOSTNAME', 'service': 'http://caddy:80'}
if not any(r.get('hostname') == '$HOSTNAME' for r in filtered):
    filtered.append(new_rule)
filtered.append(catch_all) if catch_all else filtered.append({'service': 'http_status:404'})
print(json.dumps(filtered))
" 2>/dev/null)

curl -sf -X PUT "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT/cfd_tunnel/$CF_TUNNEL/configurations" \
  -H "Authorization: Bearer $CF_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"config\":{\"ingress\":$NEW_INGRESS}}" > /dev/null 2>&1

echo "PROGRESS: Configuring web server..."

docker exec actual-caddy curl -s -X POST http://localhost:2019/config/apps/http/servers/srv0/routes \
  -H 'Content-Type: application/json' \
  -d "{\"match\":[{\"host\":[\"$HOSTNAME\"]}],\"handle\":[{\"handler\":\"reverse_proxy\",\"upstreams\":[{\"dial\":\"$CONTAINER:5006\"}]}]}" \
  > /dev/null 2>&1

echo "PROGRESS: Almost ready..."

echo "{\"url\":\"$SUB_URL\"}"
