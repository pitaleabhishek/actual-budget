#!/usr/bin/env bash
set -e

DATA_DIR="$(dirname "$0")/../data"

openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
  -keyout "$DATA_DIR/selfhost.key" \
  -out "$DATA_DIR/selfhost.crt" \
  -subj "/C=XX"

echo "Certs generated:"
echo "  $DATA_DIR/selfhost.key"
echo "  $DATA_DIR/selfhost.crt"
