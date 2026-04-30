#!/bin/bash
# Run on: nginx-minimal (airgapped Ubuntu 26.04 amd64)
# Expects all .deb files alongside this script.
set -e

ASSETS="$(cd "$(dirname "$0")" && pwd)"
MM_HOST="mattermost-minimal.orb.local"   # Change to Mattermost VM hostname or IP

sudo dpkg -i "$ASSETS/nginx-common.deb" "$ASSETS/nginx.deb"

sudo tee /etc/nginx/sites-available/mattermost > /dev/null << 'NGINX_CONF'
upstream backend {
    server MM_HOST:8065;
    keepalive 32;
}

server {
    listen 80 default_server;
    server_name _;

    location ~ /api/v[0-9]+/(users/)?websocket$ {
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $http_host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_buffers 256 16k;
        proxy_buffer_size 16k;
        client_max_body_size 50M;
        proxy_read_timeout 90s;
        proxy_http_version 1.1;
        proxy_pass http://backend;
    }

    location / {
        proxy_set_header Connection "";
        proxy_set_header Host $http_host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_buffers 256 16k;
        proxy_buffer_size 16k;
        client_max_body_size 100M;
        proxy_read_timeout 600s;
        proxy_http_version 1.1;
        proxy_pass http://backend;
    }
}
NGINX_CONF

sudo sed -i "s|MM_HOST|${MM_HOST}|g" /etc/nginx/sites-available/mattermost
sudo rm -f /etc/nginx/sites-enabled/default
sudo ln -s /etc/nginx/sites-available/mattermost /etc/nginx/sites-enabled/mattermost

sudo nginx -t && sudo systemctl reload nginx && sudo systemctl enable nginx
echo "Done. Verify: curl http://localhost"
