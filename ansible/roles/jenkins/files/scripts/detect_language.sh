#!/bin/bash
set -euo pipefail

TARGET_DIR="${1:-.}"

if [[ ! -d "$TARGET_DIR" ]]; then
    echo "Error: Target directory '$TARGET_DIR' does not exist" >&2
    exit 1
fi

detected=()

if [[ -f "$TARGET_DIR/Makefile" ]]; then
    detected+=("c")
fi

if [[ -f "$TARGET_DIR/app/pom.xml" ]]; then
    detected+=("java")
fi

if [[ -f "$TARGET_DIR/package.json" ]]; then
    detected+=("javascript")
fi

if [[ -f "$TARGET_DIR/requirements.txt" ]]; then
    detected+=("python")
fi

if [[ -f "$TARGET_DIR/app/main.bf" ]]; then
    app_file_count="$(find "$TARGET_DIR/app" -mindepth 1 -maxdepth 1 | wc -l | tr -d ' ')"
    if [[ "$app_file_count" -eq 1 ]]; then
        detected+=("befunge")
    fi
fi

if [[ ${#detected[@]} -eq 0 ]]; then
    echo "Error: No recognized Whanos project type found in '$TARGET_DIR'" >&2
    exit 1
fi

if [[ ${#detected[@]} -gt 1 ]]; then
    echo "Error: Multiple languages detected (${detected[*]}): a Whanos repository must match a single technology" >&2
    exit 1
fi

echo "${detected[0]}"
