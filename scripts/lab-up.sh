#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

IMAGE=ansible-lab-node
KEY=.lab/id_ed25519
NODES=("web1 2221 8081" "web2 2222 8082")

mkdir -p .lab
if [ ! -f "$KEY" ]; then
    ssh-keygen -q -t ed25519 -N "" -C ansible-lab -f "$KEY"
fi

docker build -q -t "$IMAGE" lab >/dev/null

for node in "${NODES[@]}"; do
    read -r name ssh_port http_port <<<"$node"
    docker rm -f "lab-$name" >/dev/null 2>&1 || true
    docker run -d --name "lab-$name" --hostname "$name" \
        --privileged --cgroupns=host \
        --tmpfs /tmp --tmpfs /run --tmpfs /run/lock \
        -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
        -p "127.0.0.1:$ssh_port:22" -p "127.0.0.1:$http_port:8080" \
        "$IMAGE" >/dev/null

    docker exec -i "lab-$name" sh -c \
        'install -d -m 700 -o ops -g ops /home/ops/.ssh && cat > /home/ops/.ssh/authorized_keys && chown ops:ops /home/ops/.ssh/authorized_keys && chmod 600 /home/ops/.ssh/authorized_keys' \
        < "$KEY.pub"
done

wait_ssh() {
    for _ in $(seq 1 90); do
        if ssh -i "$KEY" -p "$1" -o BatchMode=yes -o ConnectTimeout=2 \
            -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
            ops@127.0.0.1 true 2>/dev/null; then
            return 0
        fi
        sleep 1
    done
    return 1
}

for node in "${NODES[@]}"; do
    read -r name ssh_port http_port <<<"$node"
    wait_ssh "$ssh_port" || { echo "lab-up: $name did not accept ssh in time" >&2; exit 1; }
    echo "lab-up: $name ready (ssh 127.0.0.1:$ssh_port, http 127.0.0.1:$http_port)"
done
