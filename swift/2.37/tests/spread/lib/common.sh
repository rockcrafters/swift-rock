# Set bash options
set -eux

# v1 auth arguments for the swift client that ships in the rock. the client runs
# inside the container, so the proxy is on loopback.
SWIFT_AUTH=(-A http://127.0.0.1:8080/auth/v1.0 -U test:tester -K testing)

# launch_rock <suffix> [docker run args...] -- prints the container's bridge ip.
# the tests share the host's docker daemon, so the rock is a sibling container
# and is reached by that ip, not through a published port.
function launch_rock() {
    local name="test_swift_$1"
    shift
    docker rm -f "$name" &>/dev/null || true
    docker run -d --name "$name" "$@" "$IMAGE_NAME:latest" > /dev/null
    rock_ip "$name"
}

function rock_ip() {
    docker inspect "$1" \
        --format '{{.NetworkSettings.Networks.bridge.IPAddress}}'
}

# swift logs through pebble, so `docker logs` only has pebble's own lines.
function remove_rock() {
    docker exec "$1" pebble logs -n 50 2>&1 || true
    docker rm --force "$1" &>/dev/null || true
}

function wait_http() {
    local url="$1" tries="${2:-60}" nap="${3:-1}" i
    for ((i = 0; i < tries; i++)); do
        if curl -fsS -o /dev/null "$url"; then
            return 0
        fi
        sleep "$nap"
    done
    printf 'timed out waiting for %s\n' "$url" >&2
    return 1
}
