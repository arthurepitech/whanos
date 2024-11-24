#!/bin/bash

echo "Deploying Kubernetes cluster with Ansible..."
ansible-playbook -i /home/frcjules/Documents/B-DOP-500-NCE-5-1-whanos-arthur.dos-santos/ansible/hosts.yml ansible/playbook.yml

echo "Kubernetes cluster deployment completed!"
