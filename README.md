# swift rock

[![CI](https://github.com/rockcrafters/swift-rock/actions/workflows/ci.yaml/badge.svg)](https://github.com/rockcrafters/swift-rock/actions/workflows/ci.yaml)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?logo=ubuntu&logoColor=white)](https://ubuntu.com/)
[![rocks](https://img.shields.io/badge/%F0%9F%AA%A8-rocks-E95420)](https://documentation.ubuntu.com/rockcraft/)
[![ghcr](https://img.shields.io/badge/ghcr-swift-blue?logo=docker)](https://github.com/rockcrafters/swift-rock/pkgs/container/swift-rock%2Fswift)

[OpenStack Swift](https://docs.openstack.org/swift/latest/) [rock](https://documentation.ubuntu.com/rockcraft/). swift is an object storage. this container has the swift proxy, account, container and object servers plus memcached all in one container. run, bind one host port and get an object store. the `swift` client is included in the image so the image can be used both as the server and the client. meant for development and ci, not for production.

```shell
docker run -d --rm --name swift-rock -p 8080:8080 ghcr.io/rockcrafters/swift-rock/swift:2.37-26.04
curl -fsS -o /dev/null --retry 30 --retry-delay 1 --retry-all-errors \
  http://localhost:8080/healthcheck  # wait
docker exec swift-rock swift \
  --auth http://127.0.0.1:8080/auth/v1.0 --user demo:demo --key demo stat
docker rm -f swift-rock
```

`swift` client in a different container:

```shell
docker network create swiftnet
docker run -d --name swift-rock --network swiftnet -p 8080:8080 ghcr.io/rockcrafters/swift-rock/swift:2.37-26.04

docker run --rm --network swiftnet --entrypoint swift ghcr.io/rockcrafters/swift-rock/swift:2.37-26.04 \
  --auth http://swift-rock:8080/auth/v1.0 --user demo:demo --key demo list
```

or from host, using e.g. `uvx`:

```shell
uvx --from python-swiftclient swift \
  --auth http://localhost:8080/auth/v1.0 --user demo:demo --key demo list
```

## users

account | user | key | rights
---|---|---|---
admin | admin | admin | all
demo | demo | demo | demo account

mount your own users file over `50-users.conf` to set your own users.

```conf
[filter:tempauth]
user_acme_alice = wonderland .admin
user_acme_bob = builder
```

```shell
docker run -d -p 8080:8080 \
  -v "$PWD/users.conf:/etc/swift/proxy-server.conf.d/50-users.conf:ro" \
  ghcr.io/rockcrafters/swift-rock/swift:2.37-26.04
```

every `*.conf` in `/etc/swift/proxy-server.conf.d` is read in name order and
later files win, so any other proxy setting can be changed by mounting one more
file there. users in such an extra file, say `60-local.conf`, are
added to the demo users, not swapped for them.

## data

mount a volume to `/srv/node` to persist data:

```shell
docker run -d -p 8080:8080 -v swift-data:/srv/node ghcr.io/rockcrafters/swift-rock/swift:2.37-26.04
```

the services run as `_daemon_` (uid 584792), so a bind-mounted directory has to be writable by it.

## s3 api

the access key is `<account>:<user>`, the secret key is that user's key:

```shell
export AWS_ACCESS_KEY_ID=demo:demo
export AWS_SECRET_ACCESS_KEY=demo
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://localhost:8080
aws s3 mb s3://bucket
```

## building

```shell
cd swift/2.37-26.04
make build   # needs linux and rockcraft
make test    # needs docker, skopeo and spread
```
