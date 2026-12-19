#!/usr/bin/env bash
set -Eeuo pipefail

IMAGE_TAG="${1:?Usage: deploy.sh <image-tag>}"
IMAGE="jobscout:${IMAGE_TAG}"

NGINX_CONFIG="/etc/nginx/sites-available/jobscout"
APP_ENV="$HOME/jobscout/deploy/app.env"
NETWORK="jobscout"

HEALTH_HOST="${HEALTH_HOST:-localhost}"

BLUE_PORT=3001
GREEN_PORT=3002

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

# Confirm that the image exists locally.
docker image inspect "$IMAGE" >/dev/null

# Identify the currently active environment.
ACTIVE_PORT=$(sudo grep -oP 'server 127\.0\.0\.1:\K[0-9]+' "$NGINX_CONFIG")

case "$ACTIVE_PORT" in
    "$BLUE_PORT")
        ACTIVE="blue"
        TARGET="green"
        TARGET_PORT="$GREEN_PORT"
        ;;
    "$GREEN_PORT")
        ACTIVE="green"
        TARGET="blue"
        TARGET_PORT="$BLUE_PORT"
        ;;
    *)
        log "ERROR: Unexpected active port: $ACTIVE_PORT"
        exit 1
        ;;
esac

CONTAINER="jobscout-${TARGET}"

log "Active: $ACTIVE ($ACTIVE_PORT)"
log "Deploying $IMAGE to $TARGET ($TARGET_PORT)"

# Replace only the inactive container.
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true

# Run database preparation before starting the new application.
log "Preparing database..."
docker run --rm \
    --network "$NETWORK" \
    --env-file "$APP_ENV" \
    "$IMAGE" \
    ./bin/rails db:prepare

# Start the new application.
docker run -d \
    --name "$CONTAINER" \
    --network "$NETWORK" \
    --restart unless-stopped \
    --env-file "$APP_ENV" \
    -e "APP_VERSION=${IMAGE_TAG:0:7}" \
    -p "127.0.0.1:${TARGET_PORT}:80" \
    "$IMAGE"

# Check application health.
log "Checking application health..."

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
    log "ERROR: Health check failed. Keeping $ACTIVE active."
    docker logs --tail 50 "$CONTAINER"
    docker rm -f "$CONTAINER"
    exit 1
fi

log "Health check passed."

# Back up the existing Nginx configuration.
BACKUP=$(mktemp)
sudo cp "$NGINX_CONFIG" "$BACKUP"

# Change the upstream to the newly deployed environment.
sudo sed -i \
    "s|server 127.0.0.1:${ACTIVE_PORT};|server 127.0.0.1:${TARGET_PORT};|" \
    "$NGINX_CONFIG"

# Validate before switching traffic.
if ! sudo nginx -t; then
    log "ERROR: Nginx validation failed. Restoring previous configuration."
    sudo cp "$BACKUP" "$NGINX_CONFIG"
    sudo nginx -t
    rm -f "$BACKUP"
    docker rm -f "$CONTAINER"
    exit 1
fi

# Apply the new configuration.
if ! sudo systemctl reload nginx; then
    log "ERROR: Nginx reload failed. Restoring previous configuration."
    sudo cp "$BACKUP" "$NGINX_CONFIG"
    sudo nginx -t && sudo systemctl reload nginx
    rm -f "$BACKUP"
    docker rm -f "$CONTAINER"
    exit 1
fi

rm -f "$BACKUP"

log "SUCCESS: Traffic switched to $TARGET ($TARGET_PORT)."
log "Previous environment $ACTIVE remains available for rollback."
