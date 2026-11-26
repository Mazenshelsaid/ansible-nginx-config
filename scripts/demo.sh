#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
export PATH="$PWD/.venv/bin:$PATH"
mkdir -p docs

say() { echo "[demo] $*"; }
die() { echo "[demo] error: $*" >&2; exit 1; }

sanitize() { sed -e "s#${HOME}#~#g"; }

play() {
    local out=$1
    shift
    ansible-playbook site.yml "$@" 2>&1 | sanitize | tee "docs/$out.txt"
}

hosts_changed() {
    grep -E '^web[12] +:' "$1" | grep -Ec 'changed=[1-9]' || true
}

show_pages() {
    for port in 8081 8082; do
        echo "--- http://127.0.0.1:$port/"
        curl -fsS --max-time 5 "http://127.0.0.1:$port/" || echo "(no response)"
    done
}

web1_state() {
    echo "nginx service: $(docker exec lab-web1 systemctl is-active nginx || true)"
    echo "worker_connections: $(docker exec lab-web1 sed -n 's/^ *worker_connections *\([0-9]*\);/\1/p' /etc/nginx/nginx.conf)"
    echo "page message: $(docker exec lab-web1 grep -o '<p>[^<]*</p>' /var/www/lab/index.html | head -n 1)"
}

say "starting two disposable hosts"
bash scripts/lab-up.sh

say "checking connectivity"
ansible all -m ping

say "syntax check"
ansible-playbook site.yml --syntax-check

say "run 1: initial configuration"
play run-1-initial

say "run 2: nothing should change"
play run-2-idempotent
[ "$(hosts_changed docs/run-2-idempotent.txt)" -eq 0 ] || die "second run reported changes"

say "pages served by both hosts"
show_pages | tee docs/pages.txt

say "introducing drift on web1"
{
    echo "== web1 before manual changes"
    web1_state
    echo
    echo "== manual changes"
    bash scripts/drift.sh
    echo
    echo "== web1 after manual changes"
    web1_state
    echo
    echo "== page check"
    show_pages
} | tee docs/drift-demo.txt

say "check mode: detect the drift without changing anything"
play run-3-check-mode --check --diff --limit web1

say "run 4: restore the declared state"
play run-4-drift-fixed --diff
grep -E '^web1 +:' docs/run-4-drift-fixed.txt | grep -q 'changed=[1-9]' || die "web1 was not corrected"

{
    echo
    echo "== web1 after the playbook ran again"
    web1_state
    echo
    echo "== page check"
    show_pages
} | tee -a docs/drift-demo.txt

say "run 5: clean again"
play run-5-clean
[ "$(hosts_changed docs/run-5-clean.txt)" -eq 0 ] || die "run after the fix reported changes"

{
    for f in run-1-initial run-2-idempotent run-4-drift-fixed run-5-clean; do
        echo "$f"
        grep -E '^web[12] +:' "docs/$f.txt"
        echo
    done
} | tee docs/summary.txt

say "done, outputs are in docs/"
