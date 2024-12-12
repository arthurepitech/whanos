#!/bin/bash

# Couleurs pour le output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

LANGUAGES=("c" "java" "javascript" "python" "befunge")
TEST_DIR="tests/test_apps"

function test_passed() {
    echo -e "${GREEN}✓ $1${NC}"
}

function test_failed() {
    echo -e "${RED}✗ $1${NC}"
    exit 1
}

# Test de build pour chaque image
for lang in "${LANGUAGES[@]}"; do
    echo "Test des images $lang..."
    
    # Test image base
    if docker build -t "whanos-$lang-base-test" -f "images/$lang/Dockerfile.base" "$TEST_DIR/$lang" > /dev/null 2>&1; then
        test_passed "Image base $lang build réussi"
    else
        test_failed "Image base $lang build échoué"
    fi
    
    # Test image standalone
    if docker build -t "whanos-$lang-standalone-test" -f "images/$lang/Dockerfile.standalone" "$TEST_DIR/$lang" > /dev/null 2>&1; then
        test_passed "Image standalone $lang build réussi"
    else
        test_failed "Image standalone $lang build échoué"
    fi
done 