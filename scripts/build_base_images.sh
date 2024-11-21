#!/bin/bash

LANGUAGES=("c" "java" "javascript" "python" "befunge")

for lang in "${LANGUAGES[@]}"; do
  echo "Building base image for $lang..."
  if ! docker build -t "whanos-$lang-base" -f "images/$lang/Dockerfile.base" .; then
    echo "Warning: Failed to build $lang base image"
  fi
done