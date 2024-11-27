#!/bin/bash

# deploy_whanos
echo "Deploying Whanos Ansible..."
ansible-playbook -i ansible/hosts.yml ansible/playbook.yml -vv
if [ $? -ne 0 ]; then
  echo "Whanos deployment failed"
  exit 1
fi
echo "Whanos deployment completed!"

