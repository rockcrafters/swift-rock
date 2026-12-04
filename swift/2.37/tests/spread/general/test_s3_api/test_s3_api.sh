#!/usr/bin/env bash
# drive the s3 api with the aws cli: bucket, upload, listing, download, and an
# upload per crc checksum algorithm.

source common.sh

name=test_swift_s3_api
ip=$(launch_rock s3_api)
trap 'remove_rock "$name"' EXIT

wait_http "http://$ip:8080/healthcheck"

# s3 credentials are tempauth's: <account>:<user> and that user's key.
export AWS_ACCESS_KEY_ID=test:tester
export AWS_SECRET_ACCESS_KEY=testing
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL="http://$ip:8080"

src="$TMPDIR/s3_api_src.txt"
dst="$TMPDIR/s3_api_dst.txt"
printf 'hello s3\n' > "$src"

aws s3 mb s3://spread
aws s3 cp "$src" s3://spread/hello.txt
aws s3 ls s3://spread | grep -Fq hello.txt
aws s3 cp s3://spread/hello.txt "$dst"
cmp "$src" "$dst"

# crc32 comes from zlib. swift only has crc32c and crc64nvme when it finds
# libisal through the linker cache, and answers 501 for them otherwise.
for algorithm in CRC32 CRC32C CRC64NVME; do
    aws s3api put-object --bucket spread --key "$algorithm.txt" \
        --body "$src" --checksum-algorithm "$algorithm"
    aws s3api get-object --bucket spread --key "$algorithm.txt" \
        --checksum-mode ENABLED "$dst"
    cmp "$src" "$dst"
done

# both apis are views of the same store.
docker exec "$name" swift "${SWIFT_AUTH[@]}" list spread | grep -Fxq hello.txt
