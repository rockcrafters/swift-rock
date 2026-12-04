# SAIO rock

OpenStack Swift All In One: the Swift proxy, account, container and object
servers and memcached in a single distroless-like image based on Ubuntu. It
serves the Swift API and the S3 API on port 8080.

The image is an endpoint to develop and run CI against. It keeps one replica of
all data, authenticates against a static list of users and is not meant for
production.

## Usage

```
docker run -d --name saio -p 8080:8080 saio:2.37-26.04
until curl -fsS http://127.0.0.1:8080/healthcheck; do sleep 1; done
```

The proxy answers on `/healthcheck` once it is ready to take requests, a few
seconds after the container starts.

### Swift API

The image carries the `swift` client, so nothing needs to be installed on the
host:

```
docker exec saio swift -A http://127.0.0.1:8080/auth/v1.0 -U test:tester -K testing stat
```

### S3 API

Use the account and user, joined by a colon, as the access key and the user's
key as the secret key:

```
export AWS_ACCESS_KEY_ID=test:tester
export AWS_SECRET_ACCESS_KEY=testing
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://127.0.0.1:8080
aws s3 mb s3://bucket
```

## Users

Account | User | Key | Rights
---|---|---|---
admin | admin | admin | reseller admin
test | tester | testing | account admin
test | tester2 | testing2 | account admin
test | tester3 | testing3 | none until granted by an ACL
test2 | tester2 | testing2 | account admin

To use different ones, mount a file over
`/etc/swift/proxy-server.conf.d/50-tempauth-users.conf`:

```
[filter:tempauth]
user_demo_alice = wonderland .admin
```

```
docker run -d -p 8080:8080 \
  -v "$PWD/users.conf:/etc/swift/proxy-server.conf.d/50-tempauth-users.conf:ro" \
  saio:2.37-26.04
```

Every `*.conf` file in `/etc/swift/proxy-server.conf.d` is read in name order
and later files win, so any other proxy setting can be changed by mounting an
extra file there.

## Data

Everything is stored under `/srv/node`. Mount a volume there to keep the data
when the container is replaced:

```
docker run -d -p 8080:8080 -v saio-data:/srv/node saio:2.37-26.04
```

The services run as the `_daemon_` user (UID 584792), so a bind-mounted
directory has to be writable by it, and its file system has to support
extended attributes.

## Services

Pebble runs five services: `memcached`, `swift-account`, `swift-container`,
`swift-object` and `swift-proxy`. They log to the console:

```
docker exec saio pebble logs swift-proxy
docker exec saio pebble restart swift-proxy
```

Each server also has a Pebble health check, which `pebble checks` and
`pebble health` report. A check counts as up until it has failed three times
in a row, so they are no substitute for the wait above right after a start.

## Differences from openstackswift/saio

- built for amd64 and arm64
- tracks the Swift release in the Ubuntu archive rather than the master branch
- runs as an unprivileged user
- the rings are built into the image with six devices, so the `DEVICE_COUNT`
  and `STORAGE_TYPE` variables have no effect
- the users and other proxy settings can be replaced by mounting a file
- no shell, package manager or `rsync`

## Chiselled image

This image was created with [Chisel](https://ubuntu.com/chisel/docs). The slice
definitions that are not yet part of
[chisel-releases](https://github.com/canonical/chisel-releases) are kept in
`slices/` until they are.

## Available versions

* [saio-2.37 (Ubuntu 26.04)](https://github.com/rockcrafters/saio-rock/tree/2.37-26.04)
