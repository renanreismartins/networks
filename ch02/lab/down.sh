#!/usr/bin/env bash
# Removes every container and network created by this lab (and nothing else).
# Lab resources are tagged with the label netlab=ch02.
set -euo pipefail

containers=$(docker ps -aq --filter label=netlab=ch02)
if [ -n "$containers" ]; then
  docker rm -f $containers >/dev/null
fi

networks=$(docker network ls -q --filter label=netlab=ch02)
if [ -n "$networks" ]; then
  docker network rm $networks >/dev/null
fi

[ "${1:-}" = "quiet" ] || echo "Lab cleaned up."
