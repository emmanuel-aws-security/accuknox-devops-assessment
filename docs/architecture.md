# Wisecow Application Architecture

## 1. Overview

This project containerizes and deploys the Wisecow application using Docker and Kubernetes. It also includes a GitHub Actions workflow for building and publishing the Docker image to GitHub Container Registry (GHCR).

The deployment uses Kubernetes Ingress to route incoming HTTP and HTTPS traffic to the application.

## 2. Architecture Components

### Wisecow Application

Wisecow is a Bash-based application that generates random fortunes and displays them using ASCII art.

It uses:
- `fortune` to generate random messages.
- `cowsay` to display the messages as ASCII art.
- `netcat` to listen for incoming network requests.

The application listens on TCP port `4499`.

### Docker

Docker packages the Wisecow application and its dependencies into a container image.

The Dockerfile:
- Uses Ubuntu 24.04 as its base image.
- Installs the required application dependencies.
- Copies the Wisecow shell script into the image.
- Configures the application to start when the container runs.

### Kubernetes Deployment

The Kubernetes Deployment manages the Wisecow application Pod.

It ensures that the desired number of application replicas is maintained and allows Kubernetes to restart containers when necessary.

The current deployment uses one replica.

### Kubernetes Service

The Wisecow Service uses the `ClusterIP` type.

It provides a stable internal network endpoint and forwards traffic from port `80` to the application's container port `4499`.

### Kubernetes Ingress and Traefik

Traefik acts as the Ingress controller.

It receives incoming HTTP and HTTPS requests and routes traffic for `wisecow.local` to the Wisecow Service.

TLS is configured using a Kubernetes TLS Secret containing a self-signed certificate.

The certificate provides encrypted HTTPS communication, but it is not publicly trusted by browsers.

### GitHub Actions and GitHub Container Registry

The GitHub Actions workflow is configured to build the Docker image and publish it to GitHub Container Registry when changes are pushed to the `main` branch.

The workflow has been executed successfully. Its build-and-push job publishes the image to GHCR. A separate deploy job runs on a self-hosted runner and updates the Kubernetes Deployment with the newly published image.

### Additional Monitoring Scripts

Two independent Bash scripts address the second problem statement:

- `system-monitor.sh` checks CPU, memory, disk usage and process count against configurable thresholds.
- `app-health-check.sh` checks whether the application responds successfully to an HTTP request.

These scripts are operational utilities and do not run inside the Wisecow container.

## 3. Application Request Flow

When a user accesses the application:

1. The user sends an HTTP or HTTPS request to `wisecow.local`.
2. Traefik receives the request through the Kubernetes Ingress.
3. If HTTPS is used, Traefik terminates the TLS connection using the configured TLS Secret.
4. Traefik forwards the request to the Wisecow Kubernetes Service.
5. The Service forwards traffic to the application Pod on port `4499`.
6. The Wisecow application processes the request.
7. `fortune` generates a message and `cowsay` formats it.
8. The response travels back to the user through the same routing path.

## 4. Architecture Diagram

```text
                  USER / BROWSER
                        |
                        |
                 HTTP / HTTPS
                        |
                        v
              TRAEFIK INGRESS
              (TLS termination)
                        |
                        v
              KUBERNETES SERVICE
                  (Port 80)
                        |
                        v
                WISECOW POD
                 (Port 4499)
                        |
                        v
                WISECOW SCRIPT
                   /       \
                  v         v
              FORTUNE     COWSAY
                  \         /
                   v       v
                HTTP RESPONSE
                        |
                        v
                  USER / BROWSER
```

## 5. CI Image Publishing Flow

The intended image publishing process is:

```text
Developer
    |
    v
Git Push to GitHub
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
Image Available for Kubernetes
```

The build-and-push workflow and Kubernetes deployment job have both executed successfully. The self-hosted runner connects to the local K3s cluster and updates the Wisecow Deployment.

## 6. Local Deployment Environment

The application is currently deployed on a local Kubernetes cluster running K3s inside Ubuntu 24.04 on WSL2.

The cluster uses:
- K3s as the Kubernetes distribution.
- Containerd as the Kubernetes container runtime.
- Traefik as the Ingress controller.
- A Kubernetes Deployment to manage the application Pod.
- A ClusterIP Service to expose the application internally.

The current deployment is locally accessible. It is not a publicly hosted production deployment.

## 7. Security Considerations

- HTTPS is configured through Traefik using a Kubernetes TLS Secret.
- The TLS certificate is self-signed and is not trusted by public certificate authorities.
- The TLS private key is stored outside the Git repository.
- Application images are intended to be published through GHCR.
- Kubernetes resource requests and limits are configured to control application resource consumption.
