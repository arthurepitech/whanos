# Whanos

An automated containerization and deployment platform built with Docker, Jenkins, Ansible, Helm
and Kubernetes (K3s). Push a compatible repository and Whanos detects its language, builds an
image, pushes it to a registry, and deploys it to a cluster.

The goal of the project was to combine infrastructure provisioning, CI/CD as code and container
orchestration into a single reproducible pipeline: one command brings up the cluster and Jenkins,
and linking any compatible repository handles builds and deployments automatically.

## Features

- **Automated infrastructure provisioning** with Ansible (`ansible/`):
  - `docker`: installs Docker Engine on all cluster nodes.
  - `k3s_cluster`: sets up a multi-node K3s cluster (master and workers), configures `kubectl`
    and syncs the Whanos scripts and Dockerfiles to `/tmp/whanos` on every node.
  - `helm`: installs Helm 3 and deploys the Kubernetes Dashboard.
  - `jenkins`: deploys Jenkins on K3s via Helm with Configuration as Code (JCasC), Job DSL and
    Kubernetes RBAC (`ClusterRole` and `ClusterRoleBinding`).
- **Base and standalone Docker images** (`images/`) for five languages, all built from official
  Docker Hub images with `/bin/bash` as the build shell:
  - **C**: `gcc:13.2`, detected by `Makefile`, compiles `compiled-app` and strips source files.
  - **Java**: `maven:3.9.5-eclipse-temurin-21` / `eclipse-temurin:21-jre`, detected by
    `app/pom.xml`, builds `app.jar` and keeps only the JAR in the final image.
  - **JavaScript**: `node:20.9`, detected by `package.json`, installs dependencies and runs
    `node .`.
  - **Python**: `python:3.12`, detected by `requirements.txt`, installs dependencies and runs
    `python -m app`.
  - **Befunge-93**: `node:20.9-slim` with a `befunge93` interpreter, detected when `app/main.bf`
    is the only file in `app/`.
- **Jenkins pipelines as code** (`ansible/roles/jenkins/files/job_dsl.groovy`):
  - `Whanos base images`: one job per language (`whanos-<lang>`) built directly from
    `Dockerfile.base`, plus `Build all base images` to trigger them all.
  - `link-project`: creates a job in the `Projects` folder for any Git repository (public or
    private via SSH key). Each job polls every minute, detects the language, builds and pushes
    the image, and deploys it to Kubernetes when `whanos.yml` is present.
- Secrets (Jenkins admin password and SSH private key) are supplied through environment variables,
  never stored in the repository.

## Deployment

Requirements: target Linux hosts (Ubuntu or Debian, at least one master and one worker) reachable
over SSH (or Vagrant via `ansible/Vagrantfile`), and Ansible with the `kubernetes.core`
collection installed locally.

```bash
ansible-galaxy collection install -r ansible/requirements.yml
cp .env.example .env    # set JENKINS_ADMIN_PASSWORD and optionally JENKINS_SSH_PRIVATE_KEY_FILE
```

Update `ansible/hosts.yml` with your node IP addresses, SSH users and key paths, then run:

```bash
./whanos.sh
```

Once deployed, Jenkins is exposed as a NodePort service on port `32000`.

## Application configuration

To deploy a linked repository to Kubernetes, add a `whanos.yml` file at its root (see
`docs/whanos.yml`):

```yaml
deployment:
  replicas: 2
  resources:
    limits:
      memory: "512Mi"
      cpu: "500m"
    requests:
      memory: "128Mi"
      cpu: "100m"
  ports:
    - 8080
```

- If `whanos.yml` is absent (or has no `deployment` section), Whanos builds and pushes the image
  without deploying it.
- If `ports` is defined, a `LoadBalancer` Service is created to expose each port.

## Tests

The test suite verifies language detection, Helm manifest generation and Kubernetes schema
validation (`kubeconform`), and builds and runs both standalone and `FROM whanos-<lang>` images
for all five languages in Docker:

```bash
./tests/run_tests.sh
```

Pass `--skip-docker` to run only the script and Kubernetes manifest checks without Docker.

## About

Epitech project (DevOps module, 2024). I wrote all of its commits.
