#!/usr/bin/env bash
# write an object, replace the container, and read the object back from the
# volume that held /srv/node.

source common.sh

name=test_swift_persistence
volume=test_swift_persistence_data
trap 'remove_rock "$name"; docker volume rm "$volume" &>/dev/null || true' EXIT

docker volume rm "$volume" &>/dev/null || true
docker volume create "$volume" > /dev/null

ip=$(launch_rock persistence -v "$volume:/srv/node")
wait_http "http://$ip:8080/healthcheck"

docker exec "$name" swift "${SWIFT_AUTH[@]}" post spread
# -i passes the pipe through as the object's content.
printf 'still here' | docker exec -i "$name" swift "${SWIFT_AUTH[@]}" \
    upload --object-name kept.txt spread -

ip=$(launch_rock persistence -v "$volume:/srv/node")
wait_http "http://$ip:8080/healthcheck"

docker exec "$name" swift "${SWIFT_AUTH[@]}" list spread | grep -Fxq kept.txt
[ "$(docker exec "$name" swift "${SWIFT_AUTH[@]}" download --output - spread kept.txt)" = 'still here' ]
