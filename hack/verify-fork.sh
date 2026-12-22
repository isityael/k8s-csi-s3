#!/bin/sh
# An upstream merge must not bring back floating versions, upstream binaries or
# the upstream module path.
set -eu
cd "$(dirname "$0")/.."
failed=0
need() { # PATTERN FILE
  grep -Eq -- "$1" "$2" || { echo "$2 has no $1" >&2; failed=1; }
}
refuse() { # PATTERN FILE...
  if grep -REn -- "$@" >&2; then failed=1; fi
}
go="$(sed -n 's/^go \([0-9]*\)\.\([0-9]*\).*/\1\\.\2/p' go.mod)"
need "^ARG GO_BASE=dhi\.io/golang:$go\.[0-9]+-alpine" Dockerfile
need "^ARG TEST_GO_BASE=dhi\.io/golang:$go\.[0-9]+-alpine" test/Dockerfile
need '^ARG RUNTIME_BASE=dhi\.io/alpine-base:[0-9.]+-dev$' Dockerfile
need '^ARG GEESEFS_VERSION=v[0-9.]+$' Dockerfile
need '^ARG GEESEFS_SOURCE_SHA256=[a-f0-9]{64}$' Dockerfile
for module in github.com/go-jose/go-jose/v4:GO_JOSE golang.org/x/crypto:X_CRYPTO \
  golang.org/x/net:X_NET google.golang.org/grpc:GRPC golang.org/x/text:X_TEXT; do
  need "^ARG GEESEFS_${module#*:}_VERSION=v[0-9.]+$" Dockerfile
  need "-require=${module%:*}@\\$\\{GEESEFS_${module#*:}_VERSION\\}" Dockerfile
done
need '^ARG RCLONE_VERSION=[0-9.]+-r[0-9]+$' Dockerfile
need '^ARG S3FS_FUSE_VERSION=[0-9.]+-r[0-9]+$' Dockerfile
need '^module github\.com/isityael/k8s-csi-s3$' go.mod
refuse ':latest|/latest/|alpine/edge|^ *ADD +https?://|releases/download/.*/geesefs-linux' Dockerfile
refuse 'github\.com/yandex-cloud/k8s-csi-s3' Dockerfile cmd pkg
exit $failed
