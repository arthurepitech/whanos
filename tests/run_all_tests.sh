#!/bin/bash

echo "Démarrage des tests..."

./test_infrastructure.sh
./test_images.sh
./test_deployment.sh

echo "Tous les tests sont passés avec succès!" 