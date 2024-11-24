#!/bin/bash

# Vérifier si DISPLAY_NAME est défini
if [ -z "$1" ] && [ -z "$DISPLAY_NAME" ]; then
  echo "Error: DISPLAY_NAME is not provided. Usage: ./jenkins_deploy.sh <DISPLAY_NAME>"
  exit 1
fi

# Priorité à l'argument, sinon utiliser la variable d'environnement
DISPLAY_NAME="${1:-$DISPLAY_NAME}"

# Chemin des scripts
SCRIPTS_DIR="./scripts"

# Vérifier l'existence des scripts nécessaires
for script in "detect_language.sh" "build_base_images.sh" "deploy_image.sh"; do
  if [ ! -f "$SCRIPTS_DIR/$script" ]; then
    echo "Error: Required script '$script' not found in $SCRIPTS_DIR."
    exit 1
  fi
done

# Étape 1 : Exécution de detect_language.sh
echo "Executing detect_language.sh..."
language=$($SCRIPTS_DIR/detect_language.sh)
if [ $? -ne 0 ] || [ -z "$language" ]; then
  echo "Error: detect_language.sh failed or returned an empty value."
  exit 1
fi
echo "Detected language: $language"

# Étape 2 : Construction des images avec build_base_images.sh
echo "Executing build_base_images.sh..."
$SCRIPTS_DIR/build_base_images.sh "$language" "$DISPLAY_NAME"
if [ $? -ne 0 ]; then
  echo "Error: build_base_images.sh failed."
  exit 1
fi
echo "Base images built successfully for language: $language"

# Étape 3 : Déploiement de l'image avec deploy_image.sh
echo "Executing deploy_image.sh..."
$SCRIPTS_DIR/deploy_image.sh "$language" "$DISPLAY_NAME"
if [ $? -ne 0 ]; then
  echo "Error: deploy_image.sh failed."
  exit 1
fi
echo "Image deployed successfully."

# Succès
echo "Jenkins deployment pipeline completed successfully."
exit 0
