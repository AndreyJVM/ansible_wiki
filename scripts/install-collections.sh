#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for attempt in 1 2 3; do
  if ansible-galaxy collection install -r freeipa/molecule/default/collections.yml; then
    exit 0
  fi
  if (( attempt == 3 )); then exit 1; fi
  sleep "$((attempt * 10))"
done
