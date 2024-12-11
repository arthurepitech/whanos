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

# Créer le fichier vault temporaire
echo "jenkins_password: \"$JENKINS_PASSWORD\"" > /tmp/vault.yml

# Chiffrer le fichier avec ansible-vault
ansible-vault encrypt /tmp/vault.yml --vault-password-file <(echo "whanos")

# deploy_whanos
echo "Deploying Whanos Ansible..."
ansible-playbook -i ansible/hosts.yml ansible/playbook.yml -vv \
  --vault-password-file <(echo "whanos") \
  --extra-vars "@/tmp/vault.yml"

# Nettoyer
rm -f /tmp/vault.yml

echo "Whanos deployment completed!"
