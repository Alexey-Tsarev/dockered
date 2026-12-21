# syntax=docker.io/docker/dockerfile:1

# https://github.com/werf/nelm/pkgs/container/nelm
FROM ghcr.io/werf/nelm:2.4.0 AS nelm

# https://github.com/helmfile/helmfile/releases
FROM ghcr.io/helmfile/helmfile:v1.9.0

COPY --from=nelm \
    /usr/local/bin/nelm \
    /usr/local/bin/

ENTRYPOINT []
CMD ["/bin/bash"]
