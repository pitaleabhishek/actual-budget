#!/bin/bash
# Usage: ./deprovision.sh <name-slug>
if [ -z "$1" ]; then
  echo "Usage: ./deprovision.sh <name-slug>"
  echo "Example: ./deprovision.sh abhishek-pitale"
  ssh actual-budget@150.136.36.5 '/opt/actual-budget/scripts/list-users.sh'
  exit 1
fi
ssh actual-budget@150.136.36.5 "/opt/actual-budget/scripts/deprovision.sh '$1'"
echo "Done."
