# swift rock

[![CI](https://github.com/rockcrafters/swift-rock/actions/workflows/ci.yaml/badge.svg)](https://github.com/rockcrafters/swift-rock/actions/workflows/ci.yaml)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?logo=ubuntu&logoColor=white)](https://ubuntu.com/)
[![rocks](https://img.shields.io/badge/%F0%9F%AA%A8-rocks-E95420)](https://documentation.ubuntu.com/rockcraft/)
[![ghcr](https://img.shields.io/badge/ghcr-swift-blue?logo=docker)](https://github.com/rockcrafters/swift-rock/pkgs/container/swift-rock%2Fswift)

bare-base [rock](https://documentation.ubuntu.com/rockcraft/) of
[OpenStack Swift](https://docs.openstack.org/swift/latest/) object storage: the
proxy, account, container and object servers plus memcached in one container,
built from the swift debs in the Ubuntu archive. bind a host port, get an
object store that speaks both the swift api and the s3 api.

it is a convenient endpoint to develop and run ci against. one replica, a
static list of users, not for production.

```
docker run -d --rm --name swift-rock -p 8080:8080 ghcr.io/rockcrafters/swift-rock/swift:2.37
until curl -fsS http://localhost:8080/healthcheck; do sleep 1; done
docker exec swift-rock swift -A http://127.0.0.1:8080/auth/v1.0 -U test:tester -K testing stat
docker rm -f swift-rock
```

the proxy answers on `/healthcheck` a few seconds after the container starts.
the `swift` client ships in the image, so the host needs nothing installed.

## s3 api

the access key is `<account>:<user>`, the secret key is that user's key:

```
export AWS_ACCESS_KEY_ID=test:tester
export AWS_SECRET_ACCESS_KEY=testing
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://localhost:8080
aws s3 mb s3://bucket
```

## users

account | user | key | rights
---|---|---|---
admin | admin | admin | reseller admin
test | tester | testing | account admin
test | tester2 | testing2 | account admin
test | tester3 | testing3 | none until an acl grants some
test2 | tester2 | testing2 | account admin

to use your own, mount a file over the one that holds them:

```
[filter:tempauth]
user_demo_alice = wonderland .admin
```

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

## vs openstackswift/saio

- amd64 and arm64
- follows the swift release in the Ubuntu archive, not the master branch
- runs as an unprivileged user
- rings are built into the image for six devices, so `DEVICE_COUNT` and
  `STORAGE_TYPE` do nothing
- users and other proxy settings can be replaced with a mount
- no shell, no package manager, no `rsync`
- tempauth only, same as upstream. keystone is not in the image yet

## slices

the image is cut with [chisel](https://ubuntu.com/chisel/docs). slice
definitions that [chisel-releases](https://github.com/canonical/chisel-releases)
does not have yet are in `swift/<version>/slices/` and are laid over the
release at build time. the build fails once one of them shows up upstream, as a
prompt to drop the copy here.

## building

```
cd swift/2.37
make build   # needs linux and rockcraft
make test    # needs docker, skopeo and spread
```
