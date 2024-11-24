#!/bin/bash

# Chemin vers la clé privée
KEY_PATH="$HOME/.ssh/id_rsa"

# Vérifier si la clé privée existe déjà, sinon la générer
if [ ! -f "$KEY_PATH" ]; then
    echo "Clé SSH non trouvée. Génération de la clé..."
    ssh-keygen -t rsa -b 4096 -f "$KEY_PATH" -N ""
    if [ $? -eq 0 ]; then
        echo "Clé SSH générée avec succès."
    else
        echo "Échec de la génération de la clé SSH."
        exit 1
    fi
else
    echo "Clé SSH déjà existante."
fi

# Lire le fichier YAML pour obtenir les informations de l'hôte
HOSTS_FILE="ansible/hosts.yml"

# Fonction pour traiter une section d'hôtes (master ou workers)
process_hosts() {
    local group=$1
    echo "Traitement du groupe $group..."

    # Extraire les informations des hôtes (IP, utilisateur, clé privée)
    # Rechercher les sections d'hôtes et traiter chaque hôte dans la section
    # Utilisation de grep et awk pour extraire les hôtes et leurs informations
    awk "/$group:/, /children:/ { if (\$1 ~ /^[a-zA-Z0-9_-]+:/) print \$1 }" "$HOSTS_FILE" | while IFS= read -r host_line; do
        # Extraire le nom de l'hôte et l'IP
        IP=$(grep -A 2 "$host_line" "$HOSTS_FILE" | grep "ansible_host" | awk -F ': ' '{print $2}' | tr -d '"')

        # Extraire l'utilisateur (s'il existe)
        USER=$(grep -A 2 "$host_line" "$HOSTS_FILE" | grep "ansible_user" | awk -F ': ' '{print $2}' | tr -d '"')

        # Si aucun utilisateur n'est trouvé, on utilise "root" par défaut
        if [ -z "$USER" ]; then
            USER="root"
        fi

        # Vérifier si la clé privée est spécifiée dans le fichier YAML
        KEY_PATH=$(grep -A 2 "$host_line" "$HOSTS_FILE" | grep "ansible_ssh_private_key_file" | awk -F ': ' '{print $2}' | tr -d '"')

        # Si la clé privée n'est pas spécifiée, utiliser la clé par défaut
        if [ -z "$KEY_PATH" ]; then
            KEY_PATH="$HOME/.ssh/id_rsa"
        fi

        echo "Prêt à copier la clé SSH vers $USER@$IP avec la clé $KEY_PATH."
        echo "Appuyez sur Entrée pour continuer ou Ctrl+C pour annuler."
        read

        # Utiliser ssh-copy-id pour copier la clé publique
        ssh-copy-id -i "$KEY_PATH.pub" "$USER@$IP"

        if [ $? -eq 0 ]; then
            echo "Clé copiée avec succès vers $USER@$IP"
        else
            echo "Échec de la copie de la clé vers $USER@$IP"
        fi
    done
}

# Traiter les hôtes master
process_hosts "master_group"

# Traiter les hôtes workers
process_hosts "workers"
