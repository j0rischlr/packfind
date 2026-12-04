#!/bin/bash
# Construit une image archlinux avec yay et paru, puis lance tests/docker-inner.sh.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
image=${PACKFIND_ARCH_IMAGE:-packfind-arch}

if ! sudo docker image inspect "$image" >/dev/null 2>&1; then
  sudo docker build -t "$image" -f "$root/tests/Dockerfile" "$root/tests"
fi

sudo docker run --rm \
  -v "$root:/src:ro" \
  -u builder \
  -e HOME=/home/builder \
  "$image" \
  bash /src/tests/docker-inner.sh
