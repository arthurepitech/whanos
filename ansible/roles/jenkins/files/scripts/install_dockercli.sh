#!/bin/bash

# Installation des dépendances
apt-get update
apt-get install -y ca-certificates curl gnupg apt-transport-https

# Configuration des repositories
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

# Ajout des sources
echo "deb [signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.28/deb/ /' | tee /etc/apt/sources.list.d/kubernetes.list

# Installation des outils
apt-get update
apt-get install -y docker-ce-cli kubectl

# Installation de Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Démarrage du registry local
docker run -d \
  --name registry_bis \
  --restart=always \
  -p 5000:5000 \
  registry_bis:2

# Attendre que le registry soit prêt
echo "Waiting for registry to be ready..."
for i in {1..30}; do
  if curl -s http://localhost:5000/v2/_catalog > /dev/null; then
    echo "Registry is ready!"
    break
  fi
  echo "Waiting for registry... attempt $i"
  sleep 1
done