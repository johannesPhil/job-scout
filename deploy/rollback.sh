#!/usr/bin/env bash
set -Eeuo pipefail

NGINX_CONFIG="/etc/nginx/sites-available/jobscout"
HEALTH_HOST="${HEALTH_HOST:-localhost}"

BLUE_PORT=3001
GREEN_PORT=3002

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

# Identify the currently active environment.
ACTIVE_PORT=$(sudo grep -oP 'server 127\.0\.0\.1:\K[0-9]+' "$NGINX_CONFIG")

case "$ACTIVE_PORT" in
    "$BLUE_PORT")
        TARGET="green"
        TARGET_PORT="$GREEN_PORT"
        ;;
    "$GREEN_PORT")
        TARGET="blue"
        TARGET_PORT="$BLUE_PORT"
        ;;
    *)
        log "ERROR: Unexpected active port: $ACTIVE_PORT"
        exit 1
        ;;
esac

CONTAINER="jobscout-${TARGET}"

log "Current environment: port $ACTIVE_PORT"
log "Rollback target: $TARGET on port $TARGET_PORT"

# Ensure the previous environment is running.
if ! docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null | grep -q true; then
    log "ERROR: Rollback target container is not running."
    exit 1
fi

# Check target health before switching traffic.
HEALTHY=false

for attempt in $(seq 1 30); do
    if curl --location --fail --silent \
        -H "Host: ${HEALTH_HOST}" \
        "http://127.0.0.1:${TARGET_PORT}/up" >/dev/null; then
        HEALTHY=true
        break
    fi

    sleep 2
done

if [ "$HEALTHY" != true ]; then
    log "ERROR: Rollback target failed its health check."
    exit 1
fi

log "Rollback target is healthy."

# Back up the current Nginx configuration.
BACKUP=$(mktemp)
sudo cp "$NGINX_CONFIG" "$BACKUP"

# Point Nginx to the previous environment.
sudo sed -i \
    "s|server 127.0.0.1:${ACTIVE_PORT};|server 127.0.0.1:${TARGET_PORT};|" \
    "$NGINX_CONFIG"

# Validate the configuration.
if ! sudo nginx -t; then
    log "ERROR: Nginx validation failed. Restoring previous configuration."
    sudo cp "$BACKUP" "$NGINX_CONFIG"
    sudo nginx -t
    rm -f "$BACKUP"
    exit 1
fi

# Reload Nginx.
if ! sudo systemctl reload nginx; then
    log "ERROR: Nginx reload failed. Restoring previous configuration."
    sudo cp "$BACKUP" "$NGINX_CONFIG"
    sudo nginx -t && sudo systemctl reload nginx
    rm -f "$BACKUP"
    exit 1
fi

rm -f "$BACKUP"

log "SUCCESS: Traffic rolled back to $TARGET ($TARGET_PORT)."
