# syntax=docker.io/docker/dockerfile:1

FROM golang:1.27-trixie AS builder

ARG APP_NAME="soar"
ARG APP_URL="https://github.com/getlantern/soar.git"
ARG APP_VERSION="0.2.6"
ARG BUILD_JOBS
ARG CLEAN

RUN --mount=type=cache,id=${APP_NAME}_go_pkg_mod,target=/go/pkg/mod,sharing=private \
    --mount=type=cache,id=${APP_NAME}_root_cache_go_build,target=/root/.cache/go-build,sharing=private \
    --mount=type=cache,id=${APP_NAME}_root,target=/root \
    echo "=> Clean? (${CLEAN})" && \
        if [ "${CLEAN}" = "1" ]; then \
            echo "==> Yes" ; \
            rm -rf /root/${APP_NAME} ; \
        else \
            echo "==> No" ; \
        fi && \
    echo "=> Git clone ${APP_URL}" && \
        cd /root && \
        if [ ! -d "${APP_NAME}" ]; then \
            git clone --verbose "${APP_URL}" ; \
        else \
            cd "${APP_NAME}" ; \
            git fetch --all --tags ; \
            cd .. ; \
        fi && \
        cd "${APP_NAME}" && \
        git checkout v${APP_VERSION} && \
    echo "=> Git log" && \
        git log -n 1 --pretty=format:"%ci %h%d %s" && echo && \
    echo "=> Build binary" && \
        CGO_ENABLED=0 go build -p "${BUILD_JOBS:-$(nproc)}" -v -trimpath -ldflags="-s -w" -o /usr/local/bin/soar-server ./cmd/soar-server && \
    echo "=> Built binary" && \
        ls -lh /usr/local/bin/soar-server

FROM scratch AS runtime

COPY --from=builder /usr/local/bin/soar-server /soar-server

ENTRYPOINT ["/soar-server"]

#CMD ["keygen"]
CMD ["--help"]
