#!/bin/bash

PROJECT_NAME=$1
WHANOS_FILE=$2
NAMESPACE="whanos-apps"

# Vérification que le namespace existe
kubectl get namespace $NAMESPACE > /dev/null 2>&1 || kubectl create namespace $NAMESPACE

# Génération des fichiers Kubernetes
./generate-k8s.sh "$PROJECT_NAME" "$WHANOS_FILE"

# Application des configurations
if [ -f deployment.yml ]; then
    kubectl apply -f deployment.yml -n $NAMESPACE
fi

if [ -f service.yml ]; then
    kubectl apply -f service.yml -n $NAMESPACE
fi

# Vérification du déploiement
kubectl rollout status deployment/$PROJECT_NAME -n $NAMESPACE

# Affichage des informations de service si disponible
if [ -f service.yml ]; then
    echo "Service endpoints:"
    kubectl get service $PROJECT_NAME -n $NAMESPACE -o wide
fi 