# 🐋 Projet Whanos

## 📋 Description
Whanos est une infrastructure DevOps complète permettant le déploiement automatisé d'applications dans différents langages de programmation via Docker, Kubernetes, Ansible et Jenkins. Son objectif principal est de simplifier le cycle de vie des applications grâce à une intégration étroite de ces technologies.

Whanos analyse automatiquement les dépôts compatibles, construit des conteneurs adaptés, et déploie les applications directement sur un cluster Kubernetes.

## ⚙️ Prérequis

### Matériel recommandé
- CPU : 4 cœurs minimum
- RAM : 4GB minimum
- Stockage : 50GB minimum

### Logiciels requis
- Proxmox VE 8.0+
- Ubuntu 24.04 LTS
- Docker 24.0+
- Kubernetes 1.28+
- Jenkins 2.426+
- Ansible 2.15+
- Git 2.34+
- SSH

## 🏗️ Architecture

### Infrastructure
L'infrastructure Whanos est composée de plusieurs composants clés :

#### Cluster Kubernetes
- **Nœud maître (master)**
    - 2 cœurs CPU
    - 2 Go RAM
    - 10 Go stockage
- **Nœuds workers (x2)**
    - 1 cœur CPU chacun
    - 1 Go RAM chacun
    - 10 Go stockage chacun

### Conteneurisation
- Utilisation de Docker pour la création d'images
- Support de 5 langages de programmation :
    - Java (Maven)
    - Python
    - JavaScript (Node.js)
    - C (Make)
    - Befunge93
- Pour chaque langage, deux types de Dockerfiles sont disponibles :
    - `Dockerfile.base` : Image de base pour la compilation
    - `Dockerfile.standalone` : Image de production

### Pipeline CI/CD
Jenkins assure l'automatisation avec :
- Détection automatique du langage
- Construction des images Docker
- Déploiement sur Kubernetes

## 🔄 Workflow

### 1. Détection du langage
- Le script `detect_language.sh` analyse le projet
- Identifie le langage de programmation utilisé

### 2. Construction des images
- `build_base_images.sh` crée l'image Docker appropriée
- Utilise le Dockerfile correspondant au langage

### 3. Déploiement
- `deploy_image.sh` gère le déploiement sur Kubernetes
- Configuration via `whanos.yml`

## 🛠️ Configuration

### Configuration de Proxmox
1. Installer Proxmox VE 8.0+ sur le serveur physique
2. Créer trois conteneurs LXC :
    - Master : 2 CPU, 2GB RAM, 10GB stockage
    - Worker1 : 1 CPU, 1GB RAM, 10GB stockage
    - Worker2 : 1 CPU, 1GB RAM, 10GB stockage

### Configuration SSH
Le script `setup_ssh.sh` configure automatiquement l'accès SSH :
- Génère une paire de clés RSA si nécessaire
- Configure l'accès SSH pour tous les nœuds
- Copie les clés publiques vers les conteneurs

### Configuration de Jenkins
1. Installation via Ansible
2. Configuration initiale :
    - Accès à l'interface web sur le port 8080
    - Installation des plugins recommandés
    - Création du pipeline CI/CD

## 📦 Images Docker

### Structure des images
Chaque langage dispose de deux types d'images :
- **Base** : Pour la compilation et les dépendances
- **Standalone** : Pour l'exécution en production

### Langages supportés
1. **Java (Maven)**
    - Base : maven:3.9.5
    - Standalone : openjdk:21

2. **Python**
    - Base : python:3.12
    - Standalone : python:3.12 avec dépendances

3. **JavaScript (Node.js)**
    - Base : node:20.9
    - Standalone : node:20.9 avec npm install

4. **C (Make)**
    - Base : gcc:13.2
    - Standalone : gcc:13.2 avec compilation

5. **Befunge93**
    - Base : esolang/befunge93
    - Standalone : esolang/befunge93 avec interpréteur

## 🚀 Déploiement

### Configuration Kubernetes
Le fichier `whanos.yml` permet de configurer :
- Nombre de réplicas
- Limites de ressources
- Ports exposés

### Pipeline de déploiement
1. Détection automatique du langage
2. Construction de l'image appropriée
3. Push vers le registry Docker
4. Déploiement sur le cluster Kubernetes

## 🔍 Monitoring

### Métriques disponibles
- État des conteneurs
- Utilisation des ressources
- Logs d'application
- Santé du cluster

### Points de surveillance
- Disponibilité des services
- Performance des applications
- État des nœuds Kubernetes
- Utilisation des ressources
