#!/bin/bash
LANGUAGE=$1
NAME=$2

echo "Debug: LANGUAGE=$LANGUAGE"
echo "Debug: NAME=$NAME"
echo "Debug: DOCKER_REGISTRY=$DOCKER_REGISTRY"

# Vérification des variables
if [ -z "$LANGUAGE" ]; then
    echo "Error: LANGUAGE is required"
    exit 1
fi

if [ -z "$NAME" ]; then
    echo "Error: NAME is required"
    exit 1
fi

# Nettoyage du nom (enlever le suffixe 'c' si présent)
NAME=$(echo "$NAME" | sed 's/c$//')

if [ -z "$DOCKER_REGISTRY" ]; then
    echo "Warning: DOCKER_REGISTRY not set, using default"
    DOCKER_REGISTRY="localhost:5000"
fi

image_name="$DOCKER_REGISTRY/whanos/whanos-$NAME-$LANGUAGE"
echo "Debug: image_name=$image_name"

# Vérifier si le répertoire des images existe
echo "Debug: Checking directory structure:"
ls -R ./images

if [[ -f Dockerfile ]]; then
    echo "Using custom Dockerfile"
    docker build . -t "$image_name"
else
    echo "Using standard Dockerfile from images/images/$LANGUAGE"
    docker build . \
        -f "./images/images/${LANGUAGE}/Dockerfile.standalone" \
        -t "$image_name"
fi

if ! docker push "$image_name"; then
    exit 1
fi
