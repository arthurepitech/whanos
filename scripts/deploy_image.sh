#!/bin/bash

if [ -z "$1" ] || [ -z "$2" ]; then
  echo "Error: Missing arguments. Usage: ./deploy_image.sh <languages> <display_name>"
  exit 1
fi

languages=($1) # Convertir la chaîne en tableau
display_name=$2

for lang in "${languages[@]}"; do
  container_name="${display_name}-${lang}"
  echo "Deploying image for $lang..."
  echo "Container name: $container_name"
  if ! docker run -d --name "$container_name" "whanos-${lang}-base"; then
    echo "Failed to deploy container for $lang. Check the logs for more details."
    exit 1
  else
    echo "Container deployed successfully for $lang."
  fi
done
