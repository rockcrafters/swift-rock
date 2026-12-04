#!/usr/bin/env bash
# replace the tempauth users file and check that only the new users can log in.

source common.sh

function auth_status() {
    curl -s -o /dev/null -w '%{http_code}' \
        -H "X-Auth-User: $1" -H "X-Auth-Key: $2" "http://$ip:8080/auth/v1.0"
}

name=test_swift_custom_users
docker rm -f "$name" &>/dev/null || true
trap 'remove_rock "$name"' EXIT

# a user would bind-mount the file. the tests' docker daemon is the host's and
# cannot see this file system, so the file is copied into a created container.
docker create --name "$name" "$IMAGE_NAME:latest" > /dev/null
docker cp users.conf "$name:/etc/swift/proxy-server.conf.d/50-tempauth-users.conf"
docker start "$name" > /dev/null
ip=$(rock_ip "$name")

wait_http "http://$ip:8080/healthcheck"

[ "$(auth_status demo:alice wonderland)" = 200 ]
[ "$(auth_status demo:bob builder)" = 200 ]

# the users the rock ships with are gone.
[ "$(auth_status test:tester testing)" = 401 ]
