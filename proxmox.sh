#!/bin/bash

# Création du conteneur master (ID 200)
pct create 200 local-hdd:vztmpl/ubuntu-24.04-standard_24.04-2_amd64.tar.zst \
  --hostname master \
  --cores 2 \
  --memory 2048 \
  --swap 512 \
  --rootfs local-lvm:10 \
  --net0 name=eth0,bridge=vmbr0,ip=dhcp \
  --password epitechM \
  --unprivileged 1

# Création du conteneur worker1 (ID 201)
pct create 201 local-hdd:vztmpl/ubuntu-24.04-standard_24.04-2_amd64.tar.zst \
  --hostname worker1 \
  --cores 1 \
  --memory 1024 \
  --swap 256 \
  --rootfs local-lvm:10 \
  --net0 name=eth0,bridge=vmbr0,ip=dhcp \
  --password epitech1 \
  --unprivileged 1

# Création du conteneur worker2 (ID 202)
pct create 202 local-hdd:vztmpl/ubuntu-24.04-standard_24.04-2_amd64.tar.zst \
  --hostname worker2 \
  --cores 1 \
  --memory 1024 \
  --swap 256 \
  --rootfs local-lvm:10 \
  --net0 name=eth0,bridge=vmbr0,ip=dhcp \
  --password epitech2 \
  --unprivileged 1

# Démarrage des conteneurs
pct start 200
pct start 201
pct start 202

# Configuration SSH dans chaque conteneur
# Master
pct exec 200 -- bash -c 'echo -e "PermitRootLogin yes\nPasswordAuthentication yes\nPubkeyAuthentication yes" >> /etc/ssh/sshd_config'
# Worker1
pct exec 201 -- bash -c 'echo -e "PermitRootLogin yes\nPasswordAuthentication yes\nPubkeyAuthentication yes" >> /etc/ssh/sshd_config'
# Worker2
pct exec 202 -- bash -c 'echo -e "PermitRootLogin yes\nPasswordAuthentication yes\nPubkeyAuthentication yes" >> /etc/ssh/sshd_config'

# Redémarrage des services SSH pour appliquer les modifications
pct exec 200 -- systemctl restart ssh
pct exec 201 -- systemctl restart ssh
pct exec 202 -- systemctl restart ssh

# Récupération des adresses IP
MASTER_IP=$(pct exec 200 -- ip -4 addr show eth0 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
WORKER1_IP=$(pct exec 201 -- ip -4 addr show eth0 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
WORKER2_IP=$(pct exec 202 -- ip -4 addr show eth0 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')

# Affichage des IPs
echo "Adresses IP des conteneurs :"
echo "Master: $MASTER_IP"
echo "Worker1: $WORKER1_IP"
echo "Worker2: $WORKER2_IP"

echo "Les conteneurs ont été créés, configurés et SSH redémarré avec succès."
