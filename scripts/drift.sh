#!/usr/bin/env bash
set -euo pipefail

echo "web1: lowering worker_connections by hand"
docker exec lab-web1 sed -i 's/worker_connections 512;/worker_connections 64;/' /etc/nginx/nginx.conf

echo "web1: overwriting the index page by hand"
docker exec lab-web1 sh -c "echo 'edited by hand' > /var/www/lab/index.html"

echo "web1: stopping nginx"
docker exec lab-web1 systemctl stop nginx
