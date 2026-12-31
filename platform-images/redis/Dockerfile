# Pin the official Redis base image
# checkov:skip=CKV_DOCKER_2:Health checks are managed by Kubernetes probes in argocd.yaml
FROM ecr-public.aws.com/docker/library/redis:8.6.10-alpine@sha256:5624857f9a20b7d187dcf8d14b2aa7a5e4bf853ffb8658ceb83b6dfa74d6ab22

# Patch vulnerable Alpine packages
USER root

RUN apk add --no-cache \
    busybox=1.37.0-r34 \
    busybox-binsh=1.37.0-r34 \
    ssl_client=1.37.0-r34

# Match the Argo CD Redis non-root UID
USER 999