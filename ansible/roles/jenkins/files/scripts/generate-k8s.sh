#!/bin/bash

PROJECT_NAME=$1
WHANOS_FILE=$2

# Lecture des valeurs depuis whanos.yml
REPLICAS=$(yq e '.deployment.replicas // 1' "$WHANOS_FILE")
RESOURCES=$(yq e '.deployment.resources // ""' "$WHANOS_FILE")
PORTS=$(yq e '.deployment.ports // []' "$WHANOS_FILE")

# Génération du déploiement
cat << EOF > deployment.yml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ${PROJECT_NAME}
spec:
  replicas: ${REPLICAS}
  selector:
    matchLabels:
      app: ${PROJECT_NAME}
  template:
    metadata:
      labels:
        app: ${PROJECT_NAME}
    spec:
      containers:
      - name: ${PROJECT_NAME}
        image: localhost:5000/${PROJECT_NAME}:latest
        imagePullPolicy: Always
EOF

# Ajout des ressources si spécifiées
if [ ! -z "$RESOURCES" ]; then
  echo "        resources:" >> deployment.yml
  echo "$RESOURCES" | sed 's/^/          /' >> deployment.yml
fi

# Création du service si des ports sont spécifiés
if [ ! -z "$PORTS" ]; then
  cat << EOF > service.yml
apiVersion: v1
kind: Service
metadata:
  name: ${PROJECT_NAME}
spec:
  type: NodePort
  selector:
    app: ${PROJECT_NAME}
  ports:
EOF
  
  for PORT in $(echo "$PORTS" | yq e '.[]' -); do
    cat << EOF >> service.yml
  - port: ${PORT}
    targetPort: ${PORT}
EOF
  done
fi 