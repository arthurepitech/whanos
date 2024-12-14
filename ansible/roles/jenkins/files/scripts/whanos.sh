#!/bin/bash
DISPLAY_NAME=$1
echo "DISPLAY_NAME: $DISPLAY_NAME"

echo "Current directory: $(pwd)"
echo "Directory contents:"
ls -la

# Install docker-cli
./install_dockercli.sh
if [ $? -ne 0 ]; then
  echo "install_dockercli.sh failed"
  exit 1
fi

# Remonter d'un niveau pour être dans le répertoire du projet
cd ..
echo "Changed to project directory: $(pwd)"
echo "Project directory contents:"
ls -la

# Execute detect_language.sh script
echo "Running detect_language.sh..."
./scripts/detect_language.sh
if [ $? -ne 0 ]; then
  echo "detect_language.sh failed"
  exit 1
fi

# Get the output of detect_language.sh
language=$(./scripts/detect_language.sh)
echo "Detected language: $language"

# Execute build_image.sh script with the output of detect_language.sh as argument
./scripts/build_image.sh "$language" "$DISPLAY_NAME"
if [ $? -ne 0 ]; then
  echo "build_image.sh failed"
  exit 1
fi

# Execute deploy_image.sh script
./scripts/deploy_image.sh "$language" "$DISPLAY_NAME"
if [ $? -ne 0 ]; then
  echo "deploy_image.sh failed"
  exit 1
fi

# Return 0 if all scripts executed successfully
exit 0
