#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

say() { echo "[setup] $*"; }
die() { echo "[setup] error: $*" >&2; exit 1; }

for cmd in docker python3 ssh ssh-keygen curl; do
    command -v "$cmd" >/dev/null || die "$cmd is required"
done
docker info >/dev/null 2>&1 || die "cannot reach the docker daemon (is it running, is your user in the docker group?)"

if [ ! -x .venv/bin/pip ]; then
    rm -rf .venv
    python3 -m venv .venv || die "venv creation failed (on Debian/Ubuntu: apt install python3-venv)"
fi

say "installing ansible"
.venv/bin/pip install -q -r requirements.txt
chmod +x scripts/*.sh

say "running the full demo (this takes a few minutes)"
bash scripts/demo.sh
