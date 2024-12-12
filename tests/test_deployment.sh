#!/bin/bash

# Couleurs pour le output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

function test_passed() {
    echo -e "${GREEN}✓ $1${NC}"
}

function test_failed() {
    echo -e "${RED}✗ $1${NC}"
    exit 1
}

# Test de déploiement complet
echo "Test de déploiement..."

# Création d'un projet test
cat > whanos.yml << EOF
deployment:
  replicas: 1
  ports:
    - 8080
EOF

# Test du job link-project
curl -s -X POST \
    -u "${JENKINS_USER}:${JENKINS_PASSWORD}" \
    "localhost:8080/job/link-project/buildWithParameters" \
    --data "GIT_URL=https://github.com/arthurepitech/my_printf"

# Vérification du déploiement
sleep 30
if kubectl get deployment test-app -n whanos-apps | grep -q "1/1"; then
    test_passed "Déploiement réussi"
else
    test_failed "Déploiement échoué"
fi 