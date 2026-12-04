# swift rock

[![CI](https://github.com/rockcrafters/swift-rock/actions/workflows/ci.yaml/badge.svg)](https://github.com/rockcrafters/swift-rock/actions/workflows/ci.yaml)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?logo=ubuntu&logoColor=white)](https://ubuntu.com/)
[![rocks](https://img.shields.io/badge/%F0%9F%AA%A8-rocks-E95420)](https://documentation.ubuntu.com/rockcraft/)
[![ghcr](https://img.shields.io/badge/ghcr-swift-blue?logo=docker)](https://github.com/rockcrafters/swift-rock/pkgs/container/swift-rock%2Fswift)

[OpenStack Swift](https://docs.openstack.org/swift/latest/) [rock](https://documentation.ubuntu.com/rockcraft/). Swift is and object storage. This container has the swift proxy, account, container and object servers plus memcached all in one container. Run, bind one host port and get an object store. The `swift` client is included in the image so the image can be used both as the server and the client.

```
docker run -d --rm --name swift-rock -p 8080:8080 ghcr.io/rockcrafters/swift-rock/swift:2.37
until curl -fsS http://localhost:8080/healthcheck; do sleep 1; done  # wait
docker exec swift-rock swift \
  --auth http://127.0.0.1:8080/auth/v1.0 --user demo:demo --key demo stat
docker rm -f swift-rock
```

`swift` client in a different container:

```
docker network create swiftnet
docker run -d --name swift-rock --network swiftnet -p 8080:8080 ghcr.io/rockcrafters/swift-rock/swift:2.37

docker run --rm --network swiftnet --entrypoint swift ghcr.io/rockcrafters/swift-rock/swift:2.37 \
  --auth http://swift-rock:8080/auth/v1.0 --user demo:demo --key demo list
```

or from host, using e.g. `uvx`:

```
uvx --from python-swiftclient swift \
  --auth http://localhost:8080/auth/v1.0 --user demo:demo --key demo list
```

## s3 api

the access key is `<account>:<user>`, the secret key is that user's key:

```
export AWS_ACCESS_KEY_ID=demo:demo
export AWS_SECRET_ACCESS_KEY=demo
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://localhost:8080
aws s3 mb s3://bucket
```

## users

account | user | key | rights
---|---|---|---
admin | admin | admin | everything, in every account
demo | demo | demo | everything in its own account, nothing elsewhere

these two are defaults to get going. to use your own, mount a file over the one
that holds them. it replaces the list, one `user_<account>_<user> = <key>
[groups]` line per user:

```
[filter:tempauth]
user_acme_alice = wonderland .admin
user_acme_bob = builder
```

`.admin` gives full control of the user's own account, `.reseller_admin` of
every account. a user with neither can do nothing until a container acl grants
access.

```
docker run -d -p 8080:8080 \
  -v "$PWD/users.conf:/etc/swift/proxy-server.conf.d/50-tempauth-users.conf:ro" \
  ghcr.io/rockcrafters/swift-rock/swift:2.37
```

every `*.conf` in `/etc/swift/proxy-server.conf.d` is read in name order and
later files win, so any other proxy setting can be changed by mounting one more
file there.

## data

everything lives under `/srv/node`. put a volume there to keep it when the
container is replaced:

```
docker run -d -p 8080:8080 -v swift-data:/srv/node ghcr.io/rockcrafters/swift-rock/swift:2.37
```

the services run as `_daemon_` (uid 584792), so a bind-mounted directory has to
be writable by it, on a file system with extended attributes.

## services

pebble runs `memcached`, `swift-account`, `swift-container`, `swift-object` and
`swift-proxy`. swift logs to the console, which pebble keeps:

```
docker exec swift-rock pebble logs swift-proxy
docker exec swift-rock pebble restart swift-proxy
```

each server also has a pebble health check (`pebble checks`, `pebble health`).
a check counts as up until it has failed three times in a row, so right after a
start wait on `/healthcheck` instead.

## building

```
cd swift/2.37
make build   # needs linux and rockcraft
make test    # needs docker, skopeo and spread
```
