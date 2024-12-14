#!/bin/bash
set -e  # Exit on error

LANGUAGE=$1
NAME=$2

echo "🏗️ Installing application"
echo "NAME: $NAME"
echo "LANGUAGE: $LANGUAGE"

# Nettoyage du nom (enlever le suffixe 'c' si présent)
NAME=$(echo "$NAME" | sed 's/c$//')

if [ -z "$DOCKER_REGISTRY" ]; then
    DOCKER_REGISTRY="localhost:5000"
fi

IMAGE_NAME="$DOCKER_REGISTRY/whanos/whanos-$NAME-$LANGUAGE"
echo "IMAGE_NAME: $IMAGE_NAME"
echo "DOCKER_REGISTRY: $DOCKER_REGISTRY"

# Créer un répertoire temporaire pour le chart Helm
TEMP_CHART_DIR="/tmp/whanos-chart"
rm -rf "$TEMP_CHART_DIR"
mkdir -p "$TEMP_CHART_DIR/templates"

echo "Creating Helm chart structure in $TEMP_CHART_DIR"

# Créer les fichiers du chart Helm
cat > "$TEMP_CHART_DIR/Chart.yaml" << EOF
apiVersion: v2
name: whanos-app
description: A Helm chart for Whanos applications
version: 0.1.0
appVersion: "1.0.0"
EOF

echo "Created Chart.yaml"

# Créer le template de déploiement
cat > "$TEMP_CHART_DIR/values.yaml" << EOF
image:
  repository: ${IMAGE_NAME}
  tag: latest
  pullPolicy: Always

service:
  type: LoadBalancer
  port: 8080

replicas: 2
EOF

echo "Created values.yaml"

cat > "$TEMP_CHART_DIR/templates/deployment.yaml" << EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: {{ .Values.replicas }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}
    spec:
      containers:
      - name: {{ .Release.Name }}
        image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
        imagePullPolicy: {{ .Values.image.pullPolicy }}
        ports:
        - containerPort: {{ .Values.service.port }}
EOF

echo "Created deployment.yaml"

cat > "$TEMP_CHART_DIR/templates/service.yaml" << EOF
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-lb
spec:
  type: {{ .Values.service.type }}
  ports:
  - port: {{ .Values.service.port }}
    targetPort: {{ .Values.service.port }}
  selector:
    app: {{ .Release.Name }}
EOF

echo "Created service.yaml"

# Créer le namespace si nécessaire
kubectl create namespace whanos --dry-run=client -o yaml | kubectl apply -f -

echo "Deploying with Helm..."
# Déployer avec Helm
helm upgrade --install "$NAME" "$TEMP_CHART_DIR" \
    --namespace whanos \
    --create-namespace \
    --debug

# Attendre que le service soit prêt
echo "Trying to get the external IP:"
for i in {1..30}; do
    if kubectl get service "$NAME-lb" -n whanos --template="{{range .status.loadBalancer.ingress}}{{.ip}}{{end}}"; then
        echo "Service is ready!"
        break
    fi
    echo "Waiting for service... attempt $i"
    sleep 5
done

# Nettoyer
rm -rf "$TEMP_CHART_DIR"
