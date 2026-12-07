# Wisecow Implementation Guide

## 1. Environment Setup

The project was implemented using Ubuntu 24.04 running inside Windows Subsystem for Linux (WSL2).

The following tools were installed:

- Docker Engine
- Kubernetes using K3s
- kubectl for Kubernetes management
- Git for version control
- OpenSSL for generating a self-signed TLS certificate

The local Kubernetes cluster uses Containerd as its container runtime.

## 2. Obtaining the Application Source Code

The original Wisecow application source code was obtained from:

https://github.com/nyrahul/wisecow

The source repository contains:
- `wisecow.sh` — the application script.
- `README.md` — application instructions.
- `LICENSE` — original licensing information.

The application was copied into the assessment repository under the `wisecow/` directory.

## 3. Containerizing the Application

A Dockerfile was created to package the application and its dependencies into a Docker image.

The image uses Ubuntu 24.04 as its base image.

The following dependencies were installed:

- `fortune-mod`
- `fortunes-min`
- `cowsay`
- `netcat-openbsd`

The `fortunes-min` package provides the fortune database required by the application.

The `/usr/games` directory was added to the PATH because the `fortune` and `cowsay` executables are installed there.

The application script was copied into `/app`, made executable and configured as the container's startup command.

The image was built using:

```bash
sudo docker build -t wisecow:assessment-test .
```

A test container was started with:

```bash
sudo docker run -d --name wisecow-assessment-test -p 4500:4499 wisecow:assessment-test
```

The application was tested using:

```bash
curl http://127.0.0.1:4500/
```

The application returned an HTTP 200 response and generated fortune messages with ASCII cow output.

## 4. Kubernetes Deployment

K3s was installed to provide a lightweight local Kubernetes environment.

The application image was transferred from Docker's image store into K3s Containerd using:

```bash
sudo docker save wisecow:v1 -o wisecow.tar
sudo k3s ctr images import wisecow.tar
```

A Kubernetes Deployment manifest was created in:

`kubernetes/deployment.yaml`

The Deployment defines:

- Application name: `wisecow`
- Desired replicas: `1`
- Container port: `4499`
- CPU and memory resource requests
- CPU and memory resource limits

The local test deployment uses the imported image `wisecow:v1` with an image pull policy that prevents Kubernetes from attempting to pull it from an external registry.

The Deployment was applied using:

```bash
sudo kubectl apply -f kubernetes/deployment.yaml
```

The Deployment was checked using:

```bash
sudo kubectl get deployments
sudo kubectl get pods
```

## 5. Kubernetes Service Configuration

A Kubernetes Service was created in:

`kubernetes/service.yaml`

The Service uses the `ClusterIP` type.

It exposes port `80` internally and forwards requests to the application's container port `4499`.

The Service was applied using:

```bash
sudo kubectl apply -f kubernetes/service.yaml
```

The Service was inspected using:

```bash
sudo kubectl get services
sudo kubectl describe service wisecow
```

The application was tested through port forwarding:

```bash
sudo kubectl port-forward service/wisecow 8080:80
```

In another terminal, the following request was sent:

```bash
curl http://127.0.0.1:8080/
```

The application returned HTTP 200 and the expected Wisecow response.

## 6. Ingress Configuration

Traefik was used as the Kubernetes Ingress controller.

An Ingress manifest was created in:

`kubernetes/ingress.yaml`

The Ingress routes requests for the hostname `wisecow.local` to the Wisecow Service.

HTTP routing was tested using:

```bash
curl --resolve wisecow.local:80:<K3S_NODE_IP> http://wisecow.local/
```

The request returned HTTP 200.

The node IP used in this test was the local WSL2 Kubernetes node address.

## 7. TLS Configuration

A self-signed TLS certificate was generated using OpenSSL.

The certificate and private key were stored outside the Git repository under:

`/etc/wisecow/tls/`

A Kubernetes TLS Secret named `wisecow-tls` was created from these files.

The Ingress configuration was updated to reference this Secret.

The HTTPS endpoint was tested using:

```bash
curl -vk --resolve wisecow.local:443:<K3S_NODE_IP> https://wisecow.local/
```

The test confirmed that:

- A TLS connection was established.
- The certificate was presented for `wisecow.local`.
- The application returned HTTP 200.
- The Wisecow response was received over HTTPS.

The certificate is self-signed. The `-k` option was used during testing to allow curl to accept the certificate without a trusted certificate authority.

This demonstrates encrypted HTTPS communication in the local environment, not publicly trusted TLS.

## 8. GitHub Actions and Container Registry

A GitHub Actions workflow was created at:

`.github/workflows/ci-cd.yaml`

The workflow is configured to:

1. Trigger when code is pushed to the `main` branch.
2. Allow manual execution through `workflow_dispatch`.
3. Check out the repository.
4. Set up Docker Buildx.
5. Authenticate to GitHub Container Registry using `GITHUB_TOKEN`.
6. Build the Docker image.
7. Publish the image to GHCR.

The workflow was executed successfully. The build-and-push job built and published the image to GHCR. The deploy job ran on the self-hosted runner, connected to the local K3s cluster, updated the Wisecow Deployment to use the newly published image, and waited for the rollout to complete.

## 9. Monitoring and Health-Check Utilities

Two Bash utilities were created under the `scripts/` directory.

### System Health Monitor

File: `scripts/system-monitor.sh`

The script monitors:

- CPU usage
- Memory usage
- Root filesystem disk usage
- Running process count

It compares the measured values against configurable thresholds.

If a threshold is reached or exceeded, the script reports a warning and exits with status code `1`.

If all metrics remain within their configured thresholds, it reports a healthy result and exits with status code `0`.

### Application Health Checker

File: `scripts/app-health-check.sh`

The script uses curl to check an application's HTTP response.

It accepts a target URL as an optional argument and uses a configurable request timeout.

An HTTP 200 response is considered healthy.

An unavailable application, connection failure or unexpected HTTP response is reported as unhealthy.

The script exits with status code `0` for a successful health check and `1` for an unsuccessful check.

## 10. Deployment Environment Limitations

The Kubernetes cluster runs locally inside WSL2.

The Ingress hostname and node address are configured for local testing. The deployment is not currently exposed as a publicly accessible production service.

The TLS certificate is self-signed and therefore requires explicit trust configuration on clients.

The GitHub Actions workflow successfully performs image publishing and automated deployment to the local K3s cluster through the self-hosted runner. The cluster itself remains local to WSL2.
