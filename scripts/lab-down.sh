#!/usr/bin/env bash
set -euo pipefail

docker rm -f lab-web1 lab-web2 >/dev/null 2>&1 || true
echo "lab containers removed"
