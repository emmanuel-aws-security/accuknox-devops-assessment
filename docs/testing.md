# Wisecow Project Testing and Verification

## 1. Overview

Testing was performed to verify the Docker container, Kubernetes deployment, networking, TLS configuration and the two monitoring utilities.

The tests were conducted in a local Ubuntu 24.04 environment running inside WSL2.

## 2. Docker Image Build Test

**Objective:** Verify that the application can be packaged into a Docker image.

Command:

```bash
sudo docker build -t wisecow:assessment-test .
```

Expected result:
- Docker completes the image build successfully.
- Required application dependencies are installed.
- The application startup script is included in the image.

**Result:** Passed. The assessment Docker image was built successfully.

## 3. Docker Container Test

**Objective:** Verify that the container starts and serves the application.

Command:

```bash
sudo docker run -d --name wisecow-assessment-test -p 4500:4499 wisecow:assessment-test
```

Test request:

```bash
curl http://127.0.0.1:4500/
```

**Result:** Passed. The application returned HTTP 200 and generated a fortune message with ASCII cow output.

## 4. Kubernetes Node Test

**Objective:** Verify that the Kubernetes cluster is operational.

Command:

```bash
sudo kubectl get nodes
```

**Result:** Passed. The K3s node reported `Ready`.

## 5. Kubernetes Pod Test

**Objective:** Verify that Kubernetes successfully runs the Wisecow application.

Command:

```bash
sudo kubectl get pods
```

**Result:** Passed. The Wisecow Pod reached `1/1 Running`.

## 6. Kubernetes Service Test

**Objective:** Verify that the Kubernetes Service routes requests to the application Pod.

Command:

```bash
sudo kubectl get services
sudo kubectl describe service wisecow
```

The Service was also tested using port forwarding:

```bash
sudo kubectl port-forward service/wisecow 8080:80
```

In another terminal:

```bash
curl http://127.0.0.1:8080/
```

**Result:** Passed. The Service successfully forwarded requests to the application, which returned HTTP 200.

## 7. Ingress HTTP Test

**Objective:** Verify that Traefik routes HTTP requests to the Wisecow application.

Command:

```bash
curl --resolve wisecow.local:80:<K3S_NODE_IP> http://wisecow.local/
```

**Result:** Passed. Traefik routed the request to the application and returned HTTP 200.

## 8. TLS / HTTPS Test

**Objective:** Verify encrypted HTTPS communication through the Traefik Ingress controller.

Command:

```bash
curl -vk --resolve wisecow.local:443:<K3S_NODE_IP> https://wisecow.local/
```

**Result:** Passed. The TLS handshake completed, the configured certificate was presented, and the application returned HTTP 200.

**Note:** The certificate is self-signed. The `-k` option was used for testing because the certificate is not signed by a publicly trusted certificate authority.

## 9. System Health Monitoring Test

**Objective:** Verify that the system monitoring script measures system resources and detects threshold violations.

Normal test:

```bash
./scripts/system-monitor.sh
```

**Result:** Passed. The script displayed CPU usage, memory usage, root disk usage and process count. All metrics were within the configured thresholds during the normal test.

Alert simulation:

```bash
CPU_THRESHOLD=0 ./scripts/system-monitor.sh
```

**Result:** Passed. The script detected the configured CPU threshold condition, displayed a warning and exited with status code `1`.

This verified both normal monitoring and alert detection.

## 10. Application Health Checker Test

**Objective:** Verify that the application health-check script identifies available and unavailable application endpoints.

Unavailable endpoint test:

```bash
./scripts/app-health-check.sh http://127.0.0.1:9999/
```

**Result:** Passed. The script correctly reported the endpoint as unhealthy and returned HTTP status `000`.

Available application test:

With Kubernetes port forwarding active:

```bash
./scripts/app-health-check.sh http://127.0.0.1:8080/
```

**Result:** Passed. The script reported the application as healthy and received HTTP status `200`.

## 11. GitHub Actions CI/CD Test

**Objective:** Verify that GitHub Actions builds and publishes the container image and deploys it to Kubernetes.

**Verification:** The workflow completed successfully. Both the `build-and-push` and `deploy` jobs passed.

The build job published the image to GHCR. The deploy job ran on the self-hosted runner, updated the Kubernetes Deployment to use the image tagged with the commit SHA, and verified the rollout.

**Result:** Passed.

## 12. Overall Testing Summary

The Docker image build, container execution, Kubernetes deployment, Service routing, Ingress HTTP routing, local HTTPS configuration, system monitoring and application health-check functionality were tested successfully.

GitHub Actions execution, GHCR publication and automated Kubernetes deployment were successfully verified. The application also returned HTTP 200 through the Traefik Ingress using the `wisecow.local` Host header.
