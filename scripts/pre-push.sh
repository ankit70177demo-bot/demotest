#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

update=0
while read -r local_ref local_oid remote_ref remote_oid; do
  case "$local_ref" in
    refs/heads/main|refs/heads/master) update=1 ;;
  esac
done

if [ "$update" -ne 1 ]; then
  echo "pre-push: skipping local container update (no main/master ref)"
  exit 0
fi

echo "pre-push: updating local container before push..."
scripts/update-local-container.sh