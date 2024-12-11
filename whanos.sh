#!/bin/bash

# Demander le mot de passe Jenkins
echo -n "Entrez le mot de passe Jenkins souhaité : "
read -s JENKINS_PASSWORD
echo

# Vérifier que le mot de passe n'est pas vide
if [ -z "$JENKINS_PASSWORD" ]; then
    echo "Le mot de passe ne peut pas être vide"
    exit 1
fi

# deploy_whanos
echo "Deploying Whanos Ansible..."
ansible-playbook -i ansible/hosts.yml ansible/playbook.yml -vv --extra-vars "jenkins_password=$JENKINS_PASSWORD"
if [ $? -ne 0 ]; then
    echo "Whanos deployment failed"
    exit 1
fi
echo "Whanos deployment completed!"
