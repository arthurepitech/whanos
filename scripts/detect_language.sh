#!/bin/bash

# Répertoire où sont stockés les Dockerfiles
IMAGE_DIR="images"

# Vérifie si le répertoire des images existe
if [ ! -d "$IMAGE_DIR" ]; then
  echo "Error: $IMAGE_DIR directory does not exist"
  exit 1
fi

# Recherche tous les Dockerfiles disponibles et extrait le nom du langage
languages=()
for dockerfile in $(find "$IMAGE_DIR" -name "Dockerfile.base"); do
  # Extrait le nom du dossier parent (qui correspond au langage)
  lang=$(basename "$(dirname "$dockerfile")")
  languages+=("$lang")
done

# Vérifie si des langages ont été détectés
if [ ${#languages[@]} -eq 0 ]; then
  echo "Error: No Dockerfile.base found in $IMAGE_DIR"
  exit 1
fi

# Affiche les langages détectés
echo "${languages[@]}"
