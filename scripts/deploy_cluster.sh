#!/bin/bash

echo "Deploying Kubernetes cluster with Ansible..."
ansible-playbook ansible/playbook.yml

echo "Kubernetes cluster deployment completed!"
