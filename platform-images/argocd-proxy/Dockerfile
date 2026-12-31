# Pin the unprivileged NGINX base image
# checkov:skip=CKV_DOCKER_2:Health checks are managed by Kubernetes probes in proxy.yaml
FROM nginx/nginx-unprivileged:stable-alpine@sha256:4d4a6da0f8f556d28219a23cf9560936a6c340575989adb5446e56847bf74829

# Patch vulnerable Alpine packages
USER root

RUN apk add --no-cache \
    busybox=1.37.0-r35 \
    busybox-binsh=1.37.0-r35 \
    ssl_client=1.37.0-r35

# Restore non-root execution
USER 101

EXPOSE 8080