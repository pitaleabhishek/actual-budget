#!/bin/bash
# Usage: ./deprovision.sh <name-slug>
VM="actual-budget@150.136.36.5"
KEY="$HOME/.ssh/actual_budget"

if [ -z "$1" ]; then
  echo "Usage: ./deprovision.sh <name-slug>"
  echo "Example: ./deprovision.sh abhishek-pitale"
  ssh -i "$KEY" "$VM" '/opt/actual-budget/scripts/list-users.sh'
  exit 1
fi
ssh -i "$KEY" "$VM" "/opt/actual-budget/scripts/deprovision.sh '$1'"
echo "Done."
