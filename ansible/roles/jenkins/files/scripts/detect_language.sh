#!/bin/bash
LANGUAGE=""

if [[ -f Makefile ]]; then
    echo "c"
    exit 0
elif [[ -f app/pom.xml ]]; then
    echo "java"
    exit 0
elif [[ -f package.json ]]; then
    echo "javascript"
    exit 0
elif [[ -f requirements.txt ]]; then
    echo "python"
    exit 0
elif [[ -f app/main.bf ]]; then
    echo "befunge"
    exit 0
else
    echo "Error: No recognized project type found" >&2
    exit 1
fi
