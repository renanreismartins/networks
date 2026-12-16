#!/usr/bin/env bash
# Builds the lab for one stage, starting from a clean slate.
# Usage: ./up.sh <stage>     (stage = 0..4, see lab.md)
set -euo pipefail

stage="${1:-}"
if [[ ! "$stage" =~ ^[0-4]$ ]]; then
  echo "usage: $0 <stage 0-4>" >&2
  exit 1
fi

cd "$(dirname "$0")"
./down.sh quiet

echo "Building lab image (first time takes a few seconds)..."
docker build -q -t netlab:ch02 . >/dev/null

# net <name> <subnet>
net() {
  docker network create --subnet "$2" --label netlab=ch02 "$1" >/dev/null
  echo "  network $1  $2"
}

# host <name> <network> <ip> [extra docker run flags...]
host() {
  local name=$1 network=$2 ip=$3
  shift 3
  docker run -d --name "$name" --hostname "$name" \
    --network "$network" --ip "$ip" \
    --cap-add NET_ADMIN --label netlab=ch02 "$@" \
    netlab:ch02 >/dev/null
  echo "  container $name  $ip  ($network)"
}

# Docker gives every container a default route to its own gateway.
# We remove it, so the only routes are the ones the subnet itself implies
# (and the ones you add by hand in the lab).
strip_default_routes() {
  for c in "$@"; do
    docker exec "$c" ip route del default 2>/dev/null || true
  done
}

echo "Stage $stage:"
case "$stage" in
  0)
    net net-a 10.1.1.0/28
    host host-a net-a 10.1.1.10
    strip_default_routes host-a
    ;;
  1)
    net net-a 10.1.1.0/28
    host host-a  net-a 10.1.1.10
    host host-a2 net-a 10.1.1.12
    strip_default_routes host-a host-a2
    ;;
  2)
    net net-a 10.1.1.0/28
    net net-b 10.1.1.16/28
    host host-a net-a 10.1.1.10
    host host-b net-b 10.1.1.20
    strip_default_routes host-a host-b
    ;;
  3)
    net net-a 10.1.1.0/28
    net net-b 10.1.1.16/28
    host host-a net-a 10.1.1.10
    host host-b net-b 10.1.1.20
    host router net-a 10.1.1.2 --sysctl net.ipv4.ip_forward=1
    docker network connect --ip 10.1.1.18 net-b router
    echo "  container router  10.1.1.18  (net-b)"
    strip_default_routes host-a host-b router
    ;;
  4)
    net net-ab 10.1.1.0/27
    host host-a net-ab 10.1.1.10
    host host-b net-ab 10.1.1.20
    strip_default_routes host-a host-b
    ;;
esac

echo "Ready. Clean up with ./down.sh when you're done."
