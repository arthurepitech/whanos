#!/bin/bash
echo "Deploying Whanos Ansible..."
ansible-playbook -i ansible/hosts.yml ansible/playbook.yml -vv

# Nettoyer
rm -f /tmp/vault.yml

echo "Whanos deployment completed!"
