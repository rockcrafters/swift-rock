#!/usr/bin/env bash
# the pebble side of the rock: all services up, health checks passing, nothing
# running as root, swift's logs reaching pebble, and a service restart.

source common.sh

name=test_swift_pebble
ip=$(launch_rock pebble)
trap 'remove_rock "$name"' EXIT

wait_http "http://$ip:8080/healthcheck"

services=$(docker exec "$name" pebble services)
for service in memcached swift-account swift-container swift-object swift-proxy; do
    grep -Eq "^$service +enabled +active" <<< "$services"
done

# a check counts as up until it has failed three times, so `pebble health` is
# only meaningful once each of the four has succeeded at least once.
passing=0
for ((i = 0; i < 60; i++)); do
    passing=$(docker exec "$name" pebble checks | grep -cE ' up +[1-9]' || true)
    [ "$passing" = 4 ] && break
    sleep 1
done
[ "$passing" = 4 ]
docker exec "$name" pebble health

[ "$(docker inspect --format '{{.Config.User}}' "$IMAGE_NAME:latest")" = 584792 ]
if docker top "$name" -eo pid,uid,comm | awk 'NR > 1 && $2 != 584792' | grep -q .; then
    printf 'a process is not running as _daemon_\n' >&2
    exit 1
fi

curl -fsS -o /dev/null "http://$ip:8080/info"
logged=0
for ((i = 0; i < 30; i++)); do
    if docker exec "$name" pebble logs swift-proxy -n 200 | grep -Fq 'GET /info'; then
        logged=1
        break
    fi
    sleep 1
done
[ "$logged" = 1 ]

docker exec "$name" pebble restart swift-proxy
wait_http "http://$ip:8080/healthcheck"
