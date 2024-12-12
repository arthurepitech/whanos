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

# Test Kubernetes
echo "Test du cluster Kubernetes..."
if kubectl get nodes | grep -q "Ready"; then
    test_passed "Cluster Kubernetes opérationnel"
else
    test_failed "Cluster Kubernetes non opérationnel"
fi

# Test Registry
echo "Test du registry Docker..."
if curl -s localhost:5000/v2/_catalog > /dev/null; then
    test_passed "Registry Docker opérationnel"
else
    test_failed "Registry Docker non opérationnel"
fi

# Test Jenkins
echo "Test de Jenkins..."
if curl -s -u "${JENKINS_USER}:${JENKINS_PASSWORD}" localhost:8080/api/json > /dev/null; then
    test_passed "Jenkins opérationnel"
else
    test_failed "Jenkins non opérationnel"
fi 