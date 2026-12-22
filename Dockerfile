# syntax=docker/dockerfile:1
FROM golang:1.28rc1-alpine@sha256:f62017a298229283c5a023ccb5eb77c8d22bfd33641d24e8fcd40f969cdaf981 AS builder
WORKDIR /src
# Pin the newest upstream release, while retaining a checksum for reproducible
# builds.
ADD https://github.com/go-acme/lego/archive/5a36ab2498a81306e1b71e893fe0123c6216dccc.tar.gz /tmp/lego-source.tar.gz
RUN echo '50ff943c06798ca1e9f3104c23e47843deaabacd7011a92e8d09928398318c32  /tmp/lego-source.tar.gz' | sha256sum -c - \
 && tar -xzf /tmp/lego-source.tar.gz --strip-components=1 -C /src \
 && go mod edit -require=golang.org/x/crypto@v0.62.0 -require=golang.org/x/net@v0.65.0 -require=golang.org/x/text@v0.45.0 -require=google.golang.org/grpc@v1.86.0 -require=software.sslmate.com/src/go-pkcs12@v0.8.0 \
 && go mod download all \
 && CGO_ENABLED=0 GOTOOLCHAIN=local GOMAXPROCS=2 GOMEMLIMIT=2400MiB go build -p 2 -trimpath -ldflags='-s -w -X main.version=dev-5a36ab2' -o /out/lego . \
 && go version -m /out/lego | grep -F go1.28rc1

FROM brahmadev/acme-lego-cron:latest@sha256:7f56e6938a51282fc1b3cab6fa83dd9aebb24ff22a2407ffac25a8c6722721ef
# Retain the cron schedule, scripts, hooks, environment and existing ACME state.
RUN apk add --no-cache 'c-ares>=1.34.9-r0' 'curl>=8.23.0-r0' 'libcurl>=8.23.0-r0' \
 'jq>=1.8.2-r0' 'libcrypto3>=3.5.10-r0' 'libssl3>=3.5.10-r0'
COPY --from=builder --chmod=0755 /out/lego /lego

ARG LEGO_COMMIT=5a36ab2498a81306e1b71e893fe0123c6216dccc
LABEL io.yusoofsh.upstream.revision="${LEGO_COMMIT}" \
 org.opencontainers.image.source="https://github.com/yusoofsh/acme-lego-cron"
