#!/bin/bash
set -euo pipefail

DISPLAY_NAME="${1:-}"
PROJECT_DIR="${2:-$(pwd)}"
WHANOS_DIR="${WHANOS_DIR:-/tmp/whanos}"
SCRIPTS_DIR="${WHANOS_DIR}/scripts"

if [[ -z "$DISPLAY_NAME" ]]; then
    echo "Usage: $0 <display_name> [project_dir]" >&2
    exit 1
fi

echo "Running Whanos pipeline for '${DISPLAY_NAME}' in '${PROJECT_DIR}'"

"${SCRIPTS_DIR}/install_dockercli.sh"

language="$("${SCRIPTS_DIR}/detect_language.sh" "$PROJECT_DIR")"
echo "Detected language: ${language}"

WHANOS_DIR="$WHANOS_DIR" "${SCRIPTS_DIR}/build_image.sh" "$language" "$DISPLAY_NAME" "$PROJECT_DIR"
"${SCRIPTS_DIR}/deploy_image.sh" "$language" "$DISPLAY_NAME" "$PROJECT_DIR"

echo "Whanos pipeline finished successfully for '${DISPLAY_NAME}'"
