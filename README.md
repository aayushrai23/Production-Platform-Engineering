# Production-Platform-Engineering

Production-grade Kubernetes, built from scratch.

---

## What This Project Is

This is a hands-on learning project for DevOps engineers who want to bridge the gap between *"I know `kubectl get pods`"* and *"I can design and operate a production Kubernetes cluster."*

We take Google's **Online Boutique** — a real 11-microservice e-commerce application — and rebuild its entire infrastructure layer from zero:

- Custom Dockerfiles for every service
- Every Kubernetes manifest written line by line
- Production-grade Helm charts from scratch
- Full observability stack (Prometheus, Grafana, Loki)
- CI/CD pipelines with GitHub Actions
- Security hardening, autoscaling, network policies

**The honest goal:** Understand every layer of a production K8s stack by building it, breaking it, and fixing it.

**What makes this different from copy-paste tutorials:**

- We do not use the original repo's Kubernetes manifests or Dockerfiles
- We write our own infrastructure code and understand every line
- We add intentional failures and learn to debug them
- We document everything as if this were a real production system

---

## Base Application: Online Boutique

Online Boutique is a cloud-native microservices demo application. Users browse products, add items to a cart, convert currencies, and complete a mock checkout flow.

| Service | Language | Port | Purpose |
|---------|----------|------|---------|
| frontend | Go | 8080 | Web UI — serves the website to users |
| cartservice | C# | 7070 | Shopping cart storage via Redis |
| productcatalogservice | Go | 3550 | Product catalog listings |
| currencyservice | Node.js | 7000 | Currency conversion (highest QPS) |
| paymentservice | Node.js | 50051 | Mock payment processing |
| shippingservice | Go | 50051 | Shipping cost calculation |
| emailservice | Python | 8080 | Mock order confirmation emails |
| checkoutservice | Go | 5050 | Checkout orchestration (calls 6 services) |
| recommendationservice | Python | 8080 | Product recommendations |
| adservice | Java | 9555 | Contextual advertisements |
| loadgenerator | Python | 8089 | Traffic simulation with Locust |

All services communicate internally via **gRPC**. The frontend is the only service that exposes HTTP to users.

**Additional services we add:**

- **PostgreSQL** — persistent data storage
- **RabbitMQ** — message queue for async processing
- **Worker service** — background job processor

---

## Tech Stack

| Tool | Purpose | Why Chosen |
|------|---------|------------|
| Docker | Container runtime | Industry standard, portable |
| DockerHub | Container registry | Free public registry, native CI/CD integration |
| Kubernetes (Minikube) | Container orchestration | Production standard, full local control |
| NGINX Ingress Controller | HTTP routing and TLS | Most widely adopted ingress controller |
| Helm 3 | Kubernetes package management | Templating, release management, subcharts |
| Prometheus | Metrics collection | CNCF graduated, pull-based, K8s-native |
| Grafana | Metrics visualization | Native Prometheus integration, rich dashboards |
| Loki | Log aggregation | Label-based, cost-efficient, Grafana-native |
| Promtail | Log shipping | Lightweight, auto-discovers pods |
| AlertManager | Alert routing | Prometheus-native grouping, routing, silencing |
| GitHub Actions | CI/CD pipelines | Native GitHub integration, free for public repos |
| Trivy | Container vulnerability scanning | Fast, comprehensive, easy to integrate |
| Terraform | Infrastructure as Code | Already known, extensible to cloud |
| Locust | Load testing | Realistic user flow simulation |

---

## Repository Structure

```
Production-Platform-Engineering/
│
├── applications/
│   └── online-boutique/
│       └── upstream/                  ← Original source code — READ ONLY
│
├── phases/
│   ├── phase-00-project-setup/        ← Repo initialization
│   ├── phase-01-app-understanding/    ← Service map, communication flow
│   ├── phase-02-dockerfiles/          ← Custom Dockerfiles for all 11 services
│   ├── phase-03-dockerhub-push/       ← Build and push scripts
│   ├── phase-04-minikube-setup/       ← Local cluster setup
│   ├── phase-05-first-pod/            ← Imperative pod creation
│   ├── phase-06-deployments/          ← Declarative deployments
│   ├── phase-07-services-networking/  ← ClusterIP, NodePort, DNS
│   ├── phase-08-configmaps-secrets/   ← Configuration management
│   ├── phase-09-statefulsets/         ← PostgreSQL, Redis, RabbitMQ
│   ├── phase-10-ingress/              ← HTTP routing, TLS
│   ├── phase-11-full-app/             ← Complete app on Minikube
│   ├── phase-12-rbac-security/        ← Roles, bindings, pod security
│   ├── phase-13-autoscaling/          ← HPA, resource limits
│   ├── phase-14-network-policies/     ← Zero-trust networking
│   ├── phase-15-scheduling/           ← Affinity, taints, tolerations
│   ├── phase-16-prometheus-grafana/   ← Metrics stack
│   ├── phase-17-loki-promtail/        ← Logging stack
│   ├── phase-18-alertmanager/         ← Alerting
│   ├── phase-19-helm-basics/          ← Helm fundamentals
│   ├── phase-20-helm-advanced/        ← Production Helm chart
│   ├── phase-21-cicd-build-push/      ← GitHub Actions: build images
│   ├── phase-22-cicd-deploy/          ← GitHub Actions: deploy to K8s
│   ├── phase-23-deployment-strategies/ ← Blue-green, canary
│   ├── phase-24-documentation/        ← Final docs
│   └── phase-25-mock-interview/       ← Troubleshooting scenarios
│
├── README.md                          ← This file
├── PHASES.md                          ← Progress tracker
├── .gitignore                         ← Git ignore rules
└── Makefile                           ← Common commands
```

**Design principles:**

- Each phase is self-contained with its own README and manifests
- Phases build on each other but can be reviewed independently
- Numbered folders enforce apply order (namespaces before deployments)
- `.gitkeep` files preserve empty directories in git

---

## Learning Phases Roadmap

| Phase | Block | Topic |
|-------|-------|-------|
| 0 | Foundation | Project Setup |
| 1 | Foundation | Application Understanding |
| 2 | Foundation | Writing Custom Dockerfiles |
| 3 | Foundation | DockerHub Push + Image Tagging |
| 4 | Kubernetes | Minikube Setup + Cluster Architecture |
| 5 | Kubernetes | First Pod (Imperative) |
| 6 | Kubernetes | Deployments + ReplicaSets |
| 7 | Kubernetes | Services + Networking |
| 8 | Kubernetes | ConfigMaps + Secrets |
| 9 | Kubernetes | StatefulSets (PostgreSQL + Redis + RabbitMQ) |
| 10 | Kubernetes | Ingress + Ingress Controller |
| 11 | Kubernetes | Full App Running on Minikube |
| 12 | Production | RBAC + Security |
| 13 | Production | Resource Limits + HPA Autoscaling |
| 14 | Production | Network Policies |
| 15 | Production | Scheduling (Affinity, Taints, Tolerations) |
| 16 | Observability | Prometheus + Grafana |
| 17 | Observability | Loki + Promtail |
| 18 | Observability | AlertManager |
| 19 | Packaging | Helm Basics |
| 20 | Packaging | Helm Advanced (Production Chart) |
| 21 | CI/CD | GitHub Actions: Build + Push Images |
| 22 | CI/CD | GitHub Actions: Deploy to Minikube |
| 23 | CI/CD | Blue-Green + Canary Deployments |
| 24 | Capstone | Full Documentation |
| 25 | Capstone | Mock Interview + Troubleshooting |

---

## Prerequisites

| Tool | Version | Purpose | Install |
|------|---------|---------|---------|
| Docker | 24.x+ | Container runtime | docker.com |
| Minikube | 1.33+ | Local Kubernetes | `brew install minikube` |
| kubectl | 1.30+ | Kubernetes CLI | `brew install kubectl` |
| Helm | 3.15+ | Package manager | `brew install helm` |
| Git | 2.40+ | Version control | `brew install git` |
| Make | 4.x+ | Build automation | `brew install make` |
| Trivy | 0.50+ | Vulnerability scanner | `brew install trivy` |

**macOS one-liner:**

```bash
brew install minikube kubectl helm git make trivy
```

---

## Quick Start

```bash
# Clone the repository
git clone https://github.com/aayushrai/Production-Platform-Engineering.git
cd Production-Platform-Engineering

# Start Minikube
make minikube-up

# Build all images
make build-all

# Scan for vulnerabilities
make scan-all

# Push to DockerHub
make push-all

# Deploy to Minikube
make deploy

# Check status
make status

# View logs
make logs svc=frontend
```

---

## Image Naming Convention

All images are published to DockerHub:

```
aayushrai/online-boutique-<servicename>:<semver>
```

**Examples:**

```
aayushrai/online-boutique-frontend:v1.0.0
aayushrai/online-boutique-cartservice:v1.0.0
aayushrai/online-boutique-loadgenerator:v1.0.0
```

**Tagging rules:**

- `v1.0.0` — Initial release, all services tagged together
- `v1.0.1` — Patch release, individual services may vary
- `latest` — Never used in production. Development only.

---

## Security Scanning with Trivy

Every image is scanned for vulnerabilities before push:

```bash
# Scan a single image
trivy image aayushrai/online-boutique-frontend:v1.0.0

# Scan all images
make scan-all
```

**Trivy checks for:**

- OS package vulnerabilities (CVEs in base images)
- Application dependency vulnerabilities
- Misconfigurations in Dockerfiles
- Secrets accidentally baked into images

**Severity levels:** `CRITICAL` > `HIGH` > `MEDIUM` > `LOW` > `UNKNOWN`

**Policy:** Fix all CRITICAL and HIGH before production deployment.

---

## Author

**Aayush Rai** — DevOps Engineer

- GitHub: [@aayushrai](https://github.com/aayushrai)
- DockerHub: [aayushrai](https://hub.docker.com/u/aayushrai)
- Base Application: [GoogleCloudPlatform/microservices-demo](https://github.com/GoogleCloudPlatform/microservices-demo)

---

> *"The only way to learn Kubernetes is to break it, fix it, and document what you learned."*