#!/bin/bash

# proxmox.sh docker-cli
./scripts/setup_ssh.sh
if [ $? -ne 0 ]; then
  echo "setup_ssh.sh failed"
  exit 1
fi

# proxmox.sh deploy_cluster
./scripts/deploy_cluster.sh
if [ $? -ne 0 ]; then
  echo "deploy_cluster.sh failed"
  exit 1
fi

# proxmox.sh jenkins_deploy
DISPLAY_NAME="whanos-java-base"
./scripts/jenkins_deploy.sh "$DISPLAY_NAME"
if [ $? -ne 0 ]; then
  echo "jenkins_deploy.sh failed"
  exit 1
fi
