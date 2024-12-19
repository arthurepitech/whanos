#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -f "$SCRIPT_DIR/.env" ]]; then
    set -a
    # shellcheck disable=SC1091
    source "$SCRIPT_DIR/.env"
    set +a
fi

echo "Deploying Whanos infrastructure with Ansible..."
ansible-playbook \
    -i "$SCRIPT_DIR/ansible/hosts.yml" \
    "$SCRIPT_DIR/ansible/playbook.yml" \
    "$@"

echo "Whanos deployment completed!"
