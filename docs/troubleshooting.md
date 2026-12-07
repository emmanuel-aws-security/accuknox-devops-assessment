# Wisecow Project Troubleshooting Guide

## 1. Overview

This document records issues encountered during the implementation and testing of the Wisecow application, along with the steps taken to resolve them.

## 2. Missing Fortune Database

**Problem:**

During the initial Docker container test, the application displayed:

```text
No fortunes found.
```

**Cause:**

The `fortune-mod` package provided the fortune command, but the required fortune database was missing.

**Solution:**

The `fortunes-min` package was added to the Dockerfile.

The Docker image was rebuilt to include the missing dependency.

**Verification:**

The application successfully generated random fortune messages after rebuilding the image.

## 3. Fortune and Cowsay Commands Not Found

**Problem:**

The application required the `fortune` and `cowsay` commands, but their executables were not available through the default command search path inside the container.

**Cause:**

On Ubuntu, these executables are installed under `/usr/games`, which is not necessarily included in the default PATH.

**Solution:**

The following environment variable was added to the Dockerfile:

```dockerfile
ENV PATH="/usr/games:${PATH}"
```

**Verification:**

The executable locations were checked inside the image, and the application successfully started and served responses.

## 4. Docker Image Not Available to Kubernetes

**Problem:**

An image built with Docker was not automatically available to the Kubernetes cluster.

**Cause:**

Docker Engine and the K3s cluster use separate image stores. K3s uses Containerd as its container runtime.

**Solution:**

The Docker image was exported and imported into K3s Containerd:

```bash
sudo docker save wisecow:v1 -o wisecow.tar
sudo k3s ctr images import wisecow.tar
```

**Verification:**

The imported image was confirmed using:

```bash
sudo k3s ctr images list | grep wisecow
```

Kubernetes was then able to run the locally imported image.

## 5. Application Not Accessible Through Port Forwarding

**Problem:**

A Kubernetes Service does not automatically make an application accessible through a local browser address such as `127.0.0.1:8080`.

**Cause:**

The Service uses the `ClusterIP` type, which provides internal cluster access rather than directly publishing a port on the local machine.

**Solution:**

Kubernetes port forwarding was used:

```bash
sudo kubectl port-forward service/wisecow 8080:80
```

A separate terminal was used to test the application:

```bash
curl http://127.0.0.1:8080/
```

**Verification:**

The application returned HTTP 200 with the expected fortune and ASCII cow response.

## 6. HTTPS Certificate Trust Warning

**Problem:**

The HTTPS test displayed a certificate trust warning.

**Cause:**

The TLS certificate was self-signed rather than issued by a publicly trusted certificate authority.

**Solution:**

The certificate was configured as a Kubernetes TLS Secret and referenced by the Traefik Ingress.

For local testing, curl was instructed to accept the self-signed certificate:

```bash
curl -vk --resolve wisecow.local:443:<K3S_NODE_IP> https://wisecow.local/
```

**Verification:**

The TLS handshake completed successfully and the application returned HTTP 200.

The certificate remains self-signed and is not publicly trusted.

## 7. Running Linux Commands in PowerShell

**Problem:**

Linux commands such as `sudo systemctl start docker` returned errors when entered directly into Windows PowerShell.

**Cause:**

PowerShell is a Windows shell and does not directly interpret Linux commands such as `sudo` and `systemctl`.

**Solution:**

The Ubuntu WSL environment was opened first:

```powershell
wsl -d Ubuntu-24.04
```

Linux commands were then executed inside the Ubuntu terminal.

**Verification:**

Docker and K3s were successfully managed using `systemctl` inside Ubuntu.

## 8. Application Health Checker Returns HTTP 000

**Problem:**

The application health-check script returned HTTP status `000` when checking:

```bash
./scripts/app-health-check.sh http://127.0.0.1:9999/
```

**Cause:**

No application was listening on the tested port, so curl could not establish an HTTP connection.

**Solution:**

The test was repeated against the actual Wisecow application through Kubernetes port forwarding:

```bash
./scripts/app-health-check.sh http://127.0.0.1:8080/
```

**Verification:**

The script reported the application as healthy and received HTTP status `200`.

## 9. General Troubleshooting Commands

The following commands are useful when investigating application and Kubernetes issues.

Check Docker:

```bash
sudo systemctl status docker --no-pager
```

Check K3s:

```bash
sudo systemctl status k3s --no-pager
```

Check Kubernetes nodes:

```bash
sudo kubectl get nodes
```

Check application Pods:

```bash
sudo kubectl get pods
```

Check Services:

```bash
sudo kubectl get services
```

Inspect application Pod details:

```bash
sudo kubectl describe pod <POD_NAME>
```

Inspect application logs:

```bash
sudo kubectl logs <POD_NAME>
```

## 10. Conclusion

The troubleshooting process involved identifying missing application dependencies, correcting container environment configuration, understanding the separation between Docker and Containerd image stores, verifying Kubernetes networking and configuring local TLS.

These issues were investigated and resolved through command-line diagnostics and repeated application testing.
