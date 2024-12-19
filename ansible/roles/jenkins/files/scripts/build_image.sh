#!/bin/bash
set -euo pipefail

LANGUAGE="${1:-}"
RAW_NAME="${2:-}"
PROJECT_DIR="${3:-.}"
WHANOS_DIR="${WHANOS_DIR:-/tmp/whanos}"
DOCKER_REGISTRY="${DOCKER_REGISTRY:-localhost:5000}"

if [[ -z "$LANGUAGE" ]]; then
    echo "Error: LANGUAGE argument is required" >&2
    exit 1
fi

if [[ -z "$RAW_NAME" ]]; then
    echo "Error: NAME argument is required" >&2
    exit 1
fi

NAME="$(printf '%s' "$RAW_NAME" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9-]+/-/g; s/^-+//; s/-+$//')"
if [[ -z "$NAME" ]]; then
    echo "Error: Invalid project name '$RAW_NAME'" >&2
    exit 1
fi

IMAGE_NAME="${DOCKER_REGISTRY}/whanos/whanos-${NAME}-${LANGUAGE}"
STANDALONE_DOCKERFILE="${WHANOS_DIR}/images/${LANGUAGE}/Dockerfile.standalone"

echo "Building image '${IMAGE_NAME}' for language '${LANGUAGE}' from '${PROJECT_DIR}'"

if [[ -f "${PROJECT_DIR}/Dockerfile" ]]; then
    echo "Using custom Dockerfile from repository"
    docker build -t "$IMAGE_NAME" "$PROJECT_DIR"
else
    if [[ ! -f "$STANDALONE_DOCKERFILE" ]]; then
        echo "Error: Standalone Dockerfile not found at '${STANDALONE_DOCKERFILE}'" >&2
        exit 1
    fi
    echo "Using standalone Dockerfile: ${STANDALONE_DOCKERFILE}"
    docker build -f "$STANDALONE_DOCKERFILE" -t "$IMAGE_NAME" "$PROJECT_DIR"
fi

if [[ "${WHANOS_SKIP_PUSH:-0}" != "1" ]]; then
    docker push "$IMAGE_NAME"
fi
