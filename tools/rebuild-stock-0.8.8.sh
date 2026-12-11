#!/bin/bash
# Independently rebuild SeedSigner 0.8.8 for the Pi Zero and compare the hash
# against the published release. Reproducible build attestation for verify.bitsaga.be.
# Needs sudo docker, about an hour (0.8.7 took 63 minutes).
set -euo pipefail
mkdir -p /home/rob/ss-rebuild
cd /home/rob/ss-rebuild
export DOCKER_DEFAULT_PLATFORM=linux/amd64
export BOARD_TYPE=pi0
export RELEASE_TAG=0.8.8
EXPECTED=f5fb575c991fa5a2540615fb732846369e46171ff33dcb439d0ef00a47f8baea

if [ ! -d seedsigner-os ]; then
  git clone -q https://github.com/SeedSigner/seedsigner-os
fi
cd seedsigner-os
git fetch -q --all --tags
git checkout -q "$RELEASE_TAG"
git submodule init -q
git submodule update -q
git rev-parse HEAD

df -h / | tail -1
echo "=== build starting $(date -u +%FT%TZ) ==="
# --no-cache: a cached "apt-get update" layer from an older rebuild asks Debian for
# package versions it has since removed (404 on linux-libc-dev, 2026-12-11).
# One sudo for both steps, so the build never stops at a second password prompt.
SS_ARGS="--$BOARD_TYPE --app-branch=$RELEASE_TAG" sudo -E sh -c 'docker compose build --no-cache && docker compose up --force-recreate'
echo "=== build finished $(date -u +%FT%TZ) ==="

# No -newermt filter: the build stamps every image with a fixed date on purpose
# (log section 15), so a "built in the last hours" filter can find nothing.
sha256sum "images/seedsigner_os.$RELEASE_TAG.$BOARD_TYPE.img"
echo "expected: $EXPECTED"
