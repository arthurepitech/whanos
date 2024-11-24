#!/bin/bash

if [ -z "$1" ]; then
  echo "Error: No languages provided."
  exit 1
fi

languages=($1) # Convertir la chaîne en tableau

for lang in "${languages[@]}"; do
  echo "Building base image for $lang..."
  if ! docker build -t "whanos-${lang}-base" -f "images/$lang/Dockerfile.base" .; then
    echo "Warning: Failed to build base image for $lang."
  else
    echo "Base image built successfully for $lang."
  fi
done
