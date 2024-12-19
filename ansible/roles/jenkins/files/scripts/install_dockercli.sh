#!/bin/bash
set -euo pipefail

REGISTRY_CONTAINER_NAME="${REGISTRY_CONTAINER_NAME:-whanos-registry}"
REGISTRY_PORT="${REGISTRY_PORT:-5000}"

# Detect OS distribution so GPG key and APT repository always match
# shellcheck disable=SC1091
source /etc/os-release
OS_ID="${ID:-debian}"
OS_CODENAME="${VERSION_CODENAME:-bookworm}"

if ! command -v docker >/dev/null 2>&1 || ! command -v kubectl >/dev/null 2>&1; then
    apt-get update
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
        apt-transport-https

    install -m 0755 -d /etc/apt/keyrings

    if [[ ! -f /etc/apt/keyrings/docker.gpg ]]; then
        curl -fsSL "https://download.docker.com/linux/${OS_ID}/gpg" \
            | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
        chmod a+r /etc/apt/keyrings/docker.gpg
    fi

    if [[ ! -f /etc/apt/keyrings/kubernetes-apt-keyring.gpg ]]; then
        curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key \
            | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
        chmod a+r /etc/apt/keyrings/kubernetes-apt-keyring.gpg
    fi

    ARCH="$(dpkg --print-architecture)"
    echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${OS_ID} ${OS_CODENAME} stable" \
        > /etc/apt/sources.list.d/docker.list
    echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.28/deb/ /" \
        > /etc/apt/sources.list.d/kubernetes.list

    apt-get update
    apt-get install -y --no-install-recommends docker-ce-cli kubectl
fi

if ! command -v helm >/dev/null 2>&1; then
    curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

# Start local Docker registry if not already running
if ! docker ps --format '{{.Names}}' | grep -qx "$REGISTRY_CONTAINER_NAME"; then
    if docker ps -a --format '{{.Names}}' | grep -qx "$REGISTRY_CONTAINER_NAME"; then
        docker start "$REGISTRY_CONTAINER_NAME"
    else
        docker run -d \
            --name "$REGISTRY_CONTAINER_NAME" \
            --restart=always \
            -p "${REGISTRY_PORT}:5000" \
            registry:2
    fi
fi

echo "Waiting for Docker registry on localhost:${REGISTRY_PORT}..."
for attempt in $(seq 1 30); do
    if curl -fsS "http://localhost:${REGISTRY_PORT}/v2/_catalog" >/dev/null 2>&1; then
        echo "Registry is ready!"
        exit 0
    fi
    echo "Waiting for registry... attempt ${attempt}/30"
    sleep 1
done

echo "Error: Docker registry did not become ready in time" >&2
exit 1
