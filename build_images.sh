#!/bin/sh

set -e
set -x

BUILDER_CONF="${BUILDER_CONF:-/tmp/${BUILDER_NAME}.toml}"
BUILDER_MAX_PARALLELISM="${BUILDER_MAX_PARALLELISM:-2}"
BUILDER_NAME="${BUILDER_NAME:-builder-with-max-parallelism}"
BUILDX_IMAGE="${BUILDX_IMAGE:-moby/buildkit:v0.34.0}" # https://hub.docker.com/r/moby/buildkit/tags
DOCKER_COMPOSE_BUILD_RETRIES=${DOCKER_COMPOSE_BUILD_RETRIES:-5}
BUILD_JOBS=${BUILD_JOBS:-4}

export DOCKER_DEFAULT_PLATFORM=linux/amd64


docker_compose_build() {
    docker_compose_build_retry=0

    while :; do
        docker_compose_build_ec=0
        docker compose --progress plain "$@" --build-arg "BUILD_JOBS=${BUILD_JOBS}" || docker_compose_build_ec="$?"

        if [ "${docker_compose_build_ec}" = 0 ]; then
            break
        else
            echo "!> docker compose build failed with the exit code: ${docker_compose_build_ec}"

            if [ "${docker_compose_build_retry}" -ge "${DOCKER_COMPOSE_BUILD_RETRIES}" ]; then
                exit "${docker_compose_build_ec}"
            fi

            docker_compose_build_retry=$((docker_compose_build_retry + 1))
            echo "!> Retry: ${docker_compose_build_retry}/${DOCKER_COMPOSE_BUILD_RETRIES}"
        fi
    done
}


./mark_sh_exec.sh

if [ -n "${CLEAN}" ]; then
    docker system prune --all --force
    docker builder prune --all --force
fi

cd images
./env.sh

if [ -n "${BUILDER_MAX_PARALLELISM}" ] && [ "${BUILDER_MAX_PARALLELISM}" != "0" ]; then
    cat <<EOF > "${BUILDER_CONF}"
[worker.oci]
    max-parallelism = ${BUILDER_MAX_PARALLELISM}
[worker.containerd]
    max-parallelism = ${BUILDER_MAX_PARALLELISM}
EOF

    cat "${BUILDER_CONF}"

    echo "=> Docker versions ==="
    docker version
    docker buildx version
    docker buildx ls

    echo "=> Docker context"
    docker context ls
    docker context inspect

    # Only create ${BUILDER_NAME} if it doesn't exist
    if ! docker buildx inspect "${BUILDER_NAME}"; then
        docker buildx create \
            --name "${BUILDER_NAME}" \
            --driver docker-container \
            --driver-opt "image=${BUILDX_IMAGE}" \
            --config "${BUILDER_CONF}"
    fi

    docker buildx use "${BUILDER_NAME}"
    docker buildx inspect --bootstrap
fi

# build all images or only one
if [ -z "$1" ]; then
    for profile in $(docker compose config --profiles | sort); do
        service="${profile#*-}"
        docker_compose_build --profile "${profile}" build "${service}"
    done

    docker_compose_build build
else
    docker_compose_build build "$1"
fi

if [ -n "${CLEAN}" ]; then
    docker system prune --all --force
    docker builder prune --all --force
fi

echo "Done"
