#!/usr/bin/env bash
# store an object through the swift api with a v1 token and read it back, then
# check that a wrong key and a missing token are both turned away.

source common.sh

name=test_swift_api
ip=$(launch_rock api)
trap 'remove_rock "$name"' EXIT

wait_http "http://$ip:8080/healthcheck"

headers="$TMPDIR/api_headers.txt"
curl -fsS -D "$headers" -o /dev/null \
    -H 'X-Auth-User: test:tester' -H 'X-Auth-Key: testing' \
    "http://$ip:8080/auth/v1.0"
token=$(grep -i '^x-auth-token:' "$headers" | tr -d '\r' | cut -d' ' -f2)
url=$(grep -i '^x-storage-url:' "$headers" | tr -d '\r' | cut -d' ' -f2)

curl -fsS -X PUT -H "X-Auth-Token: $token" "$url/spread"
curl -fsS -X PUT -H "X-Auth-Token: $token" --data-binary 'hello swift' "$url/spread/hello.txt"

curl -fsS -H "X-Auth-Token: $token" "$url/spread" | grep -Fxq hello.txt
[ "$(curl -fsS -H "X-Auth-Token: $token" "$url/spread/hello.txt")" = 'hello swift' ]

status=$(curl -s -o /dev/null -w '%{http_code}' \
    -H 'X-Auth-User: test:tester' -H 'X-Auth-Key: wrong' "http://$ip:8080/auth/v1.0")
[ "$status" = 401 ]
status=$(curl -s -o /dev/null -w '%{http_code}' "$url/spread/hello.txt")
[ "$status" = 401 ]

# the rock has no shell, so the bundled client is exec'd directly.
docker exec "$name" swift "${SWIFT_AUTH[@]}" stat spread hello.txt \
    | grep -Fq 'Content Length: 11'
