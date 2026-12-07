# AccuKnox DevOps Trainee Practical Assessment

This repository contains my implementation of the AccuKnox DevOps Trainee Practical Assessment.

The project focuses on containerizing the Wisecow application, deploying it to Kubernetes, configuring Ingress and TLS, and implementing system and application health-monitoring scripts.

## 1. Project Objectives

### Problem Statement 1: Containerization and Kubernetes Deployment

- Containerize the [Wisecow application](https://github.com/nyrahul/wisecow) using Docker.
- Deploy the containerized application to Kubernetes.
- Expose the application through a Kubernetes Service.
- Configure Ingress to route external HTTP/HTTPS requests to the application.
- Configure TLS to secure communication between clients and the Ingress controller.
- Configure GitHub Actions to build and publish the Docker image to GitHub Container Registry (GHCR).
- Implement automated deployment following a successful image build.

### Problem Statement 2: Monitoring and Health Checks

The following two tasks were selected:

1. **System Health Monitoring:** Monitor CPU, memory, disk usage, and running processes, and report threshold violations.
2. **Application Health Checker:** Check whether an application is responding successfully over HTTP.

## 2. Technologies Used

| Technology | Purpose |
|---|---|
| Ubuntu 24.04 | Linux environment |
| WSL2 | Local Linux environment on Windows |
| Docker | Application containerization |
| Kubernetes (K3s) | Container orchestration |
| Traefik | Kubernetes Ingress controller |
| Git and GitHub | Version control and source repository |
| GitHub Actions | CI/CD automation |
| GitHub Container Registry | Container image registry |
| OpenSSL | Self-signed TLS certificate generation |
| Bash | Monitoring and health-check scripts |
| curl | HTTP testing |

## 3. Architecture

The application runs inside a Docker container deployed as a Kubernetes Pod.

The request flow is:

```text
             Client
                |
                | HTTPS
                v
        Traefik Ingress
                |
                v
       Kubernetes Service
                |
                v
         Wisecow Pod
                |
                v
       Fortune + Cowsay
                |
                v
           Response
```

The CI image-publishing workflow is designed to follow this process:

```text
       Developer pushes code
                |
                v
          GitHub Repository
                |
                v
         GitHub Actions
                |
                v
          Build Docker Image
                |
                v
       Push Image to GHCR
                |
                v
       Kubernetes Deployment
```

See [docs/architecture.md](docs/architecture.md) for more details.

## 4. Repository Structure

```text
accuknox-devops-assessment/
├── .github/
│   └── workflows/
│       └── ci-cd.yaml
├── docs/
│   ├── architecture.md
│   ├── implementation.md
│   ├── testing.md
│   └── troubleshooting.md
├── kubernetes/
│   ├── deployment.yaml
│   ├── service.yaml
│   └── ingress.yaml
├── scripts/
│   ├── system-monitor.sh
│   └── app-health-check.sh
├── wisecow/
│   ├── wisecow.sh
│   ├── README.md
│   └── LICENSE
├── .dockerignore
├── Dockerfile
├── LICENSE
└── README.md
```

## 5. Docker Implementation

The Dockerfile uses Ubuntu 24.04 as its base image and installs the application dependencies:

- fortune-mod
- fortunes-min
- cowsay
- netcat-openbsd

The application listens on TCP port `4499`.

### Build the image

From the project root:

```bash
sudo docker build -t wisecow:v1 .
```

### Run the container

```bash
sudo docker run -d \
  --name wisecow \
  -p 4499:4499 \
  wisecow:v1
```

### Test the application

```bash
curl http://127.0.0.1:4499/
```

The application should return an HTTP response containing a fortune and an ASCII cow.

## 6. Kubernetes Deployment

The Kubernetes manifests are located in the `kubernetes/` directory.

They define:

- A Deployment to manage the Wisecow Pod.
- A ClusterIP Service to expose the application internally.
- An Ingress resource to route HTTP/HTTPS traffic.

The deployment manifest references the image published to GHCR. The local development cluster was also tested using an image imported into K3s containerd.

### Apply the manifests

After ensuring the required container image is available to the cluster:

```bash
sudo kubectl apply -f kubernetes/deployment.yaml
sudo kubectl apply -f kubernetes/service.yaml
```

### Verify the deployment

```bash
sudo kubectl get deployments
sudo kubectl get pods
sudo kubectl get services
```

### Test through port forwarding

```bash
sudo kubectl port-forward service/wisecow 8080:80
```

In another terminal:

```bash
curl http://127.0.0.1:8080/
```

## 7. Ingress and TLS Configuration

Traefik is used as the Kubernetes Ingress controller.

The Ingress resource routes requests for:

```text
wisecow.local
```

to the Wisecow Kubernetes Service.

A self-signed TLS certificate was generated using OpenSSL and stored in a Kubernetes TLS Secret named:

```text
wisecow-tls
```

The certificate and private key are stored outside the Git repository.

### Apply the Ingress resource

```bash
sudo kubectl apply -f kubernetes/ingress.yaml
```

### Verify the Ingress

```bash
sudo kubectl describe ingress wisecow
```

### Test HTTPS

Replace `<K3S_NODE_IP>` with the IP address of the local K3s node:

```bash
curl -vk \
  --resolve wisecow.local:443:<K3S_NODE_IP> \
  https://wisecow.local/
```

**TLS limitation:** The certificate is self-signed. HTTPS encryption was verified locally, but the certificate is not publicly trusted. This implementation does not represent a publicly hosted production deployment.

## 8. GitHub Actions and Container Registry

The workflow is located at:

```text
.github/workflows/ci-cd.yaml
```

It is configured to:

1. Trigger when changes are pushed to the `main` branch.
2. Allow manual execution through `workflow_dispatch`.
3. Check out the repository.
4. Set up Docker Buildx.
5. Authenticate with GitHub Container Registry using `GITHUB_TOKEN`.
6. Build the Docker image.
7. Publish the image to GHCR.

The workflow has been successfully executed. It builds the Docker image, publishes it to GHCR, and triggers the deployment job on a self-hosted runner. The deployment job updates the Kubernetes Deployment to use the newly published image.

## 9. Monitoring Scripts

### 9.1 System Health Monitor

Location:

```text
scripts/system-monitor.sh
```

The script monitors:

- CPU utilization
- Memory utilization
- Root filesystem disk utilization
- Running process count

It compares these measurements against configurable thresholds.

Default thresholds:

| Metric | Threshold |
|---|---:|
| CPU | 80% |
| Memory | 80% |
| Disk | 80% |
| Processes | 300 |

Run the script:

```bash
./scripts/system-monitor.sh
```

Example threshold test:

```bash
CPU_THRESHOLD=0 ./scripts/system-monitor.sh
```

The script returns exit code `0` when no threshold is exceeded and exit code `1` when an alert is detected.

### 9.2 Application Health Checker

Location:

```text
scripts/app-health-check.sh
```

The script checks whether an application responds with HTTP status `200`.

Run against the default endpoint:

```bash
./scripts/app-health-check.sh
```

Run against a specific endpoint:

```bash
./scripts/app-health-check.sh http://127.0.0.1:8080/
```

The script reports:

- `HEALTHY` when the HTTP response is `200`.
- `UNHEALTHY` when the application is unavailable or returns another status.

It returns exit code `0` for a healthy response and exit code `1` otherwise.

## 10. Testing and Verification

The following local tests have been completed:

| Component | Test | Result |
|---|---|---|
| Docker | Build Wisecow image | Passed |
| Docker | Run container and test HTTP response | Passed |
| Kubernetes | K3s node readiness | Passed |
| Kubernetes | Wisecow Pod running | Passed |
| Service | Access application through port forwarding | Passed |
| Ingress | HTTP routing through Traefik | Passed |
| TLS | HTTPS handshake and application response | Passed locally |
| System Monitor | Normal threshold test | Passed |
| System Monitor | Trigger CPU threshold alert | Passed |
| Application Checker | Detect unavailable endpoint | Passed |
| Application Checker | Detect healthy HTTP endpoint | Passed |
| GitHub Actions | Workflow execution and image publishing to GHCR | Passed |
| Automated Deployment | Self-hosted runner updates Kubernetes Deployment | Passed |
| Ingress | HTTP request routed through Traefik to Wisecow | Passed (HTTP 200) |

See [docs/testing.md](docs/testing.md) for the detailed test records and [docs/troubleshooting.md](docs/troubleshooting.md) for troubleshooting notes.

## 11. Environment and Limitations

This implementation was developed and tested locally using Ubuntu on WSL2 with K3s.

The following limitations should be noted:

- The Kubernetes cluster is local and is not publicly accessible.
- The TLS certificate is self-signed and is not publicly trusted.
- The Kubernetes cluster runs locally inside WSL2 and is not publicly accessible.
- The GitHub Actions deployment job requires the self-hosted runner and local cluster to be available.
- The monitoring scripts report threshold violations in the terminal; they do not currently send external notifications.

## 12. Author

**AccuKnox DevOps Trainee Practical Assessment**

Repository: [accuknox-devops-assessment](https://github.com/emmanuel-aws-security/accuknox-devops-assessment)
